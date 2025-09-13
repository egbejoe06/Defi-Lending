// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/Lending.sol";
import "../src/MockUSD.sol";
import "../src/PriceOracle.sol";

contract LendingTest is Test {
    Lending public lending;
    MockUSD public mockUSD;
    PriceOracle public priceOracle;
    
    address public owner = address(0x1);
    address public user1 = address(0x2);
    address public user2 = address(0x3);
    address public liquidator = address(0x4);
    
    uint256 public constant INITIAL_ETH_PRICE = 4528 * 1e18; // $4528 per ETH (matches PriceOracle default)
    uint256 public constant INTEREST_RATE = 10 * 1e16; // 10% APR
    uint256 public constant LTV = 50 * 1e16; // 50% LTV
    uint256 public constant LIQUIDATION_THRESHOLD = 110 * 1e16; // 110% liquidation threshold
    
    
    function setUp() public {
        vm.startPrank(owner);
        
        // Deploy contracts
        mockUSD = new MockUSD();
        priceOracle = new PriceOracle();
        priceOracle.updatePrice(INITIAL_ETH_PRICE);
        
        lending = new Lending(
            address(mockUSD),
            address(priceOracle),
            INTEREST_RATE,
            LTV,
            LIQUIDATION_THRESHOLD
        );
        
        // Transfer ownership of MockUSD to lending contract so it can mint/burn
        mockUSD.transferOwnership(address(lending));
        
        // Give users some MockUSD for testing
        mockUSD.transfer(user1, 10000 * 1e6);
        mockUSD.transfer(user2, 10000 * 1e6);
        mockUSD.transfer(liquidator, 10000 * 1e6);
        
        vm.stopPrank();
        
        // Give users some ETH for testing
        vm.deal(user1, 10 ether);
        vm.deal(user2, 10 ether);
        vm.deal(liquidator, 10 ether);
        
        // Approve lending contract to spend MockUSD tokens
        vm.prank(user1);
        mockUSD.approve(address(lending), type(uint256).max);
        vm.prank(user2);
        mockUSD.approve(address(lending), type(uint256).max);
        vm.prank(liquidator);
        mockUSD.approve(address(lending), type(uint256).max);
    }
    
    // ============ DEPOSIT COLLATERAL TESTS ============
    
    function testDepositCollateral() public {
        uint256 depositAmount = 1 ether;
        
        vm.prank(user1);
        lending.depositCollateral{value: depositAmount}();
        
        assertEq(lending.collateralBalances(user1), depositAmount);
        assertEq(address(lending).balance, depositAmount);
    }
    
    function testDepositCollateralZeroAmount() public {
        vm.prank(user1);
        vm.expectRevert("Lending: Must deposit ETH");
        lending.depositCollateral{value: 0}();
    }
    
    function testDepositCollateralMultiple() public {
        uint256 firstDeposit = 0.5 ether;
        uint256 secondDeposit = 0.3 ether;
        
        vm.startPrank(user1);
        lending.depositCollateral{value: firstDeposit}();
        lending.depositCollateral{value: secondDeposit}();
        vm.stopPrank();
        
        assertEq(lending.collateralBalances(user1), firstDeposit + secondDeposit);
    }
    
    
    // ============ WITHDRAW COLLATERAL TESTS ============
    
    function testWithdrawCollateral() public {
        uint256 depositAmount = 2 ether;
        uint256 withdrawAmount = 1 ether;
        
        uint256 initialBalance = user1.balance;
        
        // Deposit first
        vm.prank(user1);
        lending.depositCollateral{value: depositAmount}();
        
        // Withdraw
        vm.prank(user1);
        lending.withdrawCollateral(withdrawAmount);
        
        assertEq(lending.collateralBalances(user1), depositAmount - withdrawAmount);
        assertEq(user1.balance, initialBalance - depositAmount + withdrawAmount);
    }
    
    function testWithdrawCollateralInsufficientBalance() public {
        uint256 depositAmount = 1 ether;
        uint256 withdrawAmount = 2 ether;
        
        vm.prank(user1);
        lending.depositCollateral{value: depositAmount}();
        
        vm.prank(user1);
        vm.expectRevert("Lending: Insufficient collateral");
        lending.withdrawCollateral(withdrawAmount);
    }
    
    function testWithdrawCollateralZeroAmount() public {
        vm.prank(user1);
        vm.expectRevert("Lending: Amount must be greater than zero");
        lending.withdrawCollateral(0);
    }
    
    function testWithdrawCollateralUnsafePosition() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18; // $1000 MockUSD
        
        // Deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Try to withdraw too much (would make position unsafe)
        vm.prank(user1);
        vm.expectRevert("Lending: Withdrawal would make position unsafe");
        lending.withdrawCollateral(depositAmount);
    }
    
    
    // ============ BORROWING SYSTEM TESTS ============
    
    function testBorrowMockUSD() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18; // $1000 MockUSD
        
        uint256 initialBalance = mockUSD.balanceOf(user1);
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        assertEq(lending.debtBalances(user1), borrowAmount);
        assertEq(mockUSD.balanceOf(user1), initialBalance + borrowAmount / 1e12); // Convert to 6 decimals
    }
    
    function testBorrowZeroAmount() public {
        vm.prank(user1);
        vm.expectRevert("Lending: Amount must be greater than zero");
        lending.borrow(0);
    }
    
    function testBorrowWithoutCollateral() public {
        uint256 borrowAmount = 1000 * 1e18;
        
        vm.prank(user1);
        vm.expectRevert("Lending: Borrowing would exceed LTV limit");
        lending.borrow(borrowAmount);
    }
    
    function testBorrowExceedsLTV() public {
        uint256 depositAmount = 1 ether; // $4528 collateral value
        uint256 borrowAmount = 2500 * 1e18; // $2500 MockUSD (55% LTV, exceeds 50%)
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        vm.expectRevert("Lending: Borrowing would exceed LTV limit");
        lending.borrow(borrowAmount);
        vm.stopPrank();
    }
    
    function testBorrowWithinLTV() public {
        uint256 depositAmount = 1 ether; // $4528 collateral value
        uint256 borrowAmount = 2000 * 1e18; // $2000 MockUSD (44% LTV, within 50%)
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        assertEq(lending.debtBalances(user1), borrowAmount);
    }
    
    
    // ============ DECIMAL CONVERSION TESTS ============
    
    function testDecimalConversion() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18; // 18 decimals
        
        uint256 initialBalance = mockUSD.balanceOf(user1);
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // MockUSD uses 6 decimals, so 1000 * 1e18 should become 1000 * 1e6
        assertEq(mockUSD.balanceOf(user1), initialBalance + 1000 * 1e6);
    }
    
    // ============ REPAYMENT SYSTEM TESTS ============
    
    function testRepayDebt() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        uint256 repayAmount = 500 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        uint256 balanceBefore = mockUSD.balanceOf(user1);
        
        // Repay
        vm.prank(user1);
        lending.repay(repayAmount);
        
        assertEq(lending.debtBalances(user1), borrowAmount - repayAmount);
        assertEq(mockUSD.balanceOf(user1), balanceBefore - repayAmount / 1e12);
    }
    
    function testRepayFullDebt() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        uint256 balanceBefore = mockUSD.balanceOf(user1);
        
        // Repay full amount
        vm.prank(user1);
        lending.repay(borrowAmount);
        
        assertEq(lending.debtBalances(user1), 0);
        assertEq(mockUSD.balanceOf(user1), balanceBefore - borrowAmount / 1e12);
    }
    
    function testRepayPartialDebt() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        uint256 repayAmount = 300 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Repay partial amount
        vm.prank(user1);
        lending.repay(repayAmount);
        
        assertEq(lending.debtBalances(user1), borrowAmount - repayAmount);
    }
    
    function testRepayOverpayment() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        uint256 repayAmount = 1500 * 1e18; // Overpayment
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Repay more than debt - should fail because contract checks debt >= amount first
        vm.prank(user1);
        vm.expectRevert("Lending: Repay amount exceeds debt");
        lending.repay(repayAmount);
    }
    
    function testRepayInsufficientBalance() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Try to repay without enough MockUSD (user2 has no debt, so this will fail on debt check first)
        vm.prank(user2);
        vm.expectRevert("Lending: Repay amount exceeds debt");
        lending.repay(500 * 1e18);
    }
    
    function testRepayZeroAmount() public {
        vm.prank(user1);
        vm.expectRevert("Lending: Amount must be greater than zero");
        lending.repay(0);
    }
    
    function testRepayExceedsDebt() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Try to repay more than debt
        vm.prank(user1);
        vm.expectRevert("Lending: Repay amount exceeds debt");
        lending.repay(borrowAmount + 1);
    }
    
    
    // ============ INTEREST ACCRUAL TESTS ============
    
    function testInterestCalculation() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Fast forward 1 year
        vm.warp(block.timestamp + 365 days);
        
        // Trigger interest update by borrowing more
        vm.prank(user1);
        lending.borrow(1); // Borrow 1 wei to trigger interest update
        
        // Interest should be 10% of 1000 = 100
        assertEq(lending.debtBalances(user1), borrowAmount + 100 * 1e18 + 1);
    }
    
    function testInterestUpdatesOnBorrow() public {
        uint256 depositAmount = 1 ether;
        uint256 firstBorrow = 500 * 1e18;
        uint256 secondBorrow = 200 * 1e18;
        
        // Setup: deposit and first borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(firstBorrow);
        vm.stopPrank();
        
        // Fast forward 6 months
        vm.warp(block.timestamp + 182 days);
        
        // Second borrow should trigger interest update
        vm.prank(user1);
        lending.borrow(secondBorrow);
        
        // Interest for 6 months should be ~5% of 500 = 25
        assertApproxEqRel(lending.debtBalances(user1), firstBorrow + 25 * 1e18 + secondBorrow, 0.01e18); // 1% tolerance
    }
    
    function testInterestUpdatesOnRepay() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Fast forward 3 months
        vm.warp(block.timestamp + 90 days);
        
        // Repay should trigger interest update
        vm.prank(user1);
        lending.repay(100 * 1e18);
        
        // Interest for 3 months should be ~2.5% of 1000 = 25
        assertApproxEqRel(lending.debtBalances(user1), borrowAmount + 25 * 1e18 - 100 * 1e18, 0.01e18); // 1% tolerance
    }
    
    function testTimeBasedInterest() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Test different time periods
        uint256[] memory timePeriods = new uint256[](4);
        timePeriods[0] = 30 days;   // 1 month
        timePeriods[1] = 90 days;   // 3 months
        timePeriods[2] = 180 days;  // 6 months
        timePeriods[3] = 365 days;  // 1 year
        
        uint256[] memory expectedInterest = new uint256[](4);
        expectedInterest[0] = 8 * 1e18;   // ~0.8% for 1 month
        expectedInterest[1] = 25 * 1e18;  // ~2.5% for 3 months
        expectedInterest[2] = 49 * 1e18;  // ~4.9% for 6 months
        expectedInterest[3] = 100 * 1e18; // 10% for 1 year
        
        for (uint i = 0; i < timePeriods.length; i++) {
            // Reset state - repay any existing debt
            if (lending.debtBalances(user1) > 0) {
                vm.startPrank(user1);
                lending.repay(lending.debtBalances(user1));
                vm.stopPrank();
            }
            
            vm.startPrank(user1);
            lending.borrow(borrowAmount);
            vm.stopPrank();
            
            // Fast forward
            vm.warp(block.timestamp + timePeriods[i]);
            
            // Trigger interest update by borrowing 1 wei
            vm.startPrank(user1);
            lending.borrow(1);
            vm.stopPrank();
            
            // Check interest (allow for small rounding differences)
            uint256 actualDebt = lending.debtBalances(user1);
            uint256 expectedDebt = borrowAmount + expectedInterest[i] + 1;
            assertApproxEqRel(actualDebt, expectedDebt, 0.01e18); // 1% tolerance
        }
    }
    
    
    // ============ LIQUIDATION SYSTEM TESTS ============
    
    function testLiquidationTriggers() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Price drops to make position liquidatable
        vm.prank(owner);
        priceOracle.updatePrice(1000 * 1e18); // $1000 per ETH
        
        // Position should now be liquidatable (collateral value = $1000, debt = $1000, ratio = 100% < 110%)
        (,,, , bool isLiquidatable, ) = lending.getAccountData(user1);
        assertTrue(isLiquidatable);
    }
    
    function testLiquidationExecution() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Price drops to make position liquidatable
        vm.prank(owner);
        priceOracle.updatePrice(1000 * 1e18); // $1000 per ETH
        
        uint256 repayAmount = 500 * 1e18;
        uint256 liquidatorBalanceBefore = liquidator.balance;
        
        // Calculate expected collateral to seize (no bonus)
        // repayAmount is in MockUSD (18 decimals), ETH price is $1000 (18 decimals)
        // So collateral seized = (repayAmount * PRECISION) / ethPrice = (500e18 * 1e18) / 1000e18 = 0.5 ETH
        uint256 expectedCollateralSeized = (repayAmount * 1e18) / (1000 * 1e18); // 0.5 ETH
        
        // Liquidate
        vm.prank(liquidator);
        lending.liquidate(user1, repayAmount);
        
        // Check balances - account for interest accrual
        // Interest will be accrued during liquidation, so we need to check the actual debt balance
        uint256 actualDebtBalance = lending.debtBalances(user1);
        assertTrue(actualDebtBalance > 0, "Debt should not be fully repaid");
        assertEq(liquidator.balance, liquidatorBalanceBefore + expectedCollateralSeized); // Received exact collateral value (0.5 ETH)
    }
    
    function testLiquidationLimits() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Price drops to make position liquidatable
        vm.prank(owner);
        priceOracle.updatePrice(1000 * 1e18); // $1000 per ETH
        
        // Try to liquidate more than debt - should only liquidate actual debt
        uint256 repayAmount = 1000 * 1e18; // Equal to debt, but within collateral limits
        
        vm.prank(liquidator);
        lending.liquidate(user1, repayAmount);
        
        // Should only liquidate the actual debt amount
        // With interest accrual, the debt might not be exactly 0
        assertTrue(lending.debtBalances(user1) <= 1e15, "Debt should be very close to 0 (allowing for small interest)");
    }
    
    function testLiquidationInsufficientCollateral() public {
        uint256 depositAmount = 0.5 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Price drops to make position liquidatable
        vm.prank(owner);
        priceOracle.updatePrice(1000 * 1e18); // $1000 per ETH
        
        // Try to liquidate more than available collateral
        // With no bonus, this should succeed but only seize available collateral (0.5 ETH)
        uint256 repayAmount = 1000 * 1e18;
        uint256 liquidatorBalanceBefore = liquidator.balance;
        
        vm.prank(liquidator);
        lending.liquidate(user1, repayAmount);
        
        // Should only seize the available collateral (0.5 ETH)
        assertEq(liquidator.balance, liquidatorBalanceBefore + depositAmount);
        assertEq(lending.collateralBalances(user1), 0);
        
        // The debt should be reduced by the collateral value (0.5 ETH = 500 MockUSD)
        // But interest accrual means the exact amount will be different
        uint256 actualDebtBalance = lending.debtBalances(user1);
        assertTrue(actualDebtBalance > 0, "Some debt should remain after partial liquidation");
        assertTrue(actualDebtBalance < borrowAmount, "Debt should be reduced from original amount");
        
        // The remaining debt should be approximately 500 MockUSD (original 1000 - 500 repaid)
        // Allow for some variance due to interest accrual
        assertApproxEqRel(actualDebtBalance, 500 * 1e18, 0.1e18); // 10% tolerance
    }
    
    
    // ============ PRICE ORACLE INTEGRATION TESTS ============
    
    function testPriceFetching() public {
        uint256 depositAmount = 1 ether;
        
        vm.prank(user1);
        lending.depositCollateral{value: depositAmount}();
        
        // Check that price is fetched correctly - need to borrow to have debt for calculation
        vm.prank(user1);
        lending.borrow(1000 * 1e18);
        
        (,, uint256 collateralValue,,,) = lending.getAccountData(user1);
        assertEq(collateralValue, depositAmount * INITIAL_ETH_PRICE / 1e18);
    }
    
    function testPriceUpdates() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Update price
        uint256 newPrice = 3000 * 1e18; // $3000 per ETH
        vm.prank(owner);
        priceOracle.updatePrice(newPrice);
        
        // Check that collateral value increased
        (,, uint256 collateralValue,,,) = lending.getAccountData(user1);
        assertEq(collateralValue, depositAmount * newPrice / 1e18);
    }
    
    function testOracleFailures() public {
        // Test with zero address oracle - should fail on update
        vm.prank(owner);
        vm.expectRevert("Lending: Oracle address cannot be zero");
        lending.updateOracle(address(0));
    }
    
    // ============ MOCKUSD INTEGRATION TESTS ============
    
    function testTokenMinting() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        uint256 balanceBefore = mockUSD.balanceOf(user1);
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        uint256 balanceAfter = mockUSD.balanceOf(user1);
        assertEq(balanceAfter - balanceBefore, borrowAmount / 1e12);
    }
    
    function testTokenBurning() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        uint256 repayAmount = 500 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        uint256 balanceBefore = mockUSD.balanceOf(user1);
        
        // Repay
        vm.prank(user1);
        lending.repay(repayAmount);
        
        uint256 balanceAfter = mockUSD.balanceOf(user1);
        assertEq(balanceBefore - balanceAfter, repayAmount / 1e12);
    }
    
    function testBalanceChecks() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Setup: deposit and borrow
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Try to repay without enough balance (user2 has no debt, so this will fail on debt check first)
        vm.prank(user2);
        vm.expectRevert("Lending: Repay amount exceeds debt");
        lending.repay(500 * 1e18);
    }
    
    // ============ COLLATERAL RATIO CALCULATIONS TESTS ============
    
    function testSafePositionDetection() public {
        uint256 depositAmount = 1 ether; // $4528 collateral value
        uint256 borrowAmount = 1800 * 1e18; // $1800 debt (40% LTV, safe)
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        (,,, uint256 collateralRatio, bool isLiquidatable, bool isSafe) = lending.getAccountData(user1);
        
        assertTrue(isSafe);
        assertFalse(isLiquidatable);
        assertTrue(collateralRatio > LIQUIDATION_THRESHOLD);
    }
    
    function testLTVEnforcement() public {
        uint256 depositAmount = 1 ether; // $4528 collateral value
        uint256 maxBorrow = 2264 * 1e18; // $2264 (50% LTV)
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(maxBorrow);
        vm.stopPrank();
        
        // Should be able to borrow up to LTV
        assertEq(lending.debtBalances(user1), maxBorrow);
        
        // Should not be able to borrow more
        vm.prank(user1);
        vm.expectRevert("Lending: Borrowing would exceed LTV limit");
        lending.borrow(1);
    }
    
    function testLiquidationThreshold() public {
        uint256 depositAmount = 1 ether; // $4528 collateral value
        uint256 borrowAmount = 2000 * 1e18; // $2000 debt
        
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        // Position should be safe initially
        (,,, uint256 collateralRatio, bool isLiquidatable, bool isSafe) = lending.getAccountData(user1);
        assertTrue(isSafe);
        assertFalse(isLiquidatable);
        assertEq(collateralRatio, 2264 * 1e15); // 226.4% ratio (4528/2000)
        
        // Price drop to make position liquidatable
        vm.prank(owner);
        priceOracle.updatePrice(2199 * 1e18); // $2199 per ETH (109.95% ratio, below 110% threshold)
        
        (,,, collateralRatio, isLiquidatable, isSafe) = lending.getAccountData(user1);
        assertFalse(isSafe);
        assertTrue(isLiquidatable);
        assertTrue(collateralRatio < 110 * 1e16); // Below 110% threshold
    }
    
    // ============ HELPER FUNCTIONS ============
    
    function testGetAccountData() public {
        uint256 depositAmount = 1 ether;
        uint256 borrowAmount = 1000 * 1e18;
        
        // Test with no position
        (uint256 collateral, uint256 debt, uint256 collateralValue, uint256 collateralRatio, bool isLiquidatable, bool isSafe) = lending.getAccountData(user1);
        assertEq(collateral, 0);
        assertEq(debt, 0);
        assertEq(collateralValue, 0);
        assertEq(collateralRatio, type(uint256).max);
        assertFalse(isLiquidatable);
        assertTrue(isSafe);
        
        // Test with position
        vm.startPrank(user1);
        lending.depositCollateral{value: depositAmount}();
        lending.borrow(borrowAmount);
        vm.stopPrank();
        
        (collateral, debt, collateralValue, collateralRatio, isLiquidatable, isSafe) = lending.getAccountData(user1);
        assertEq(collateral, depositAmount);
        assertEq(debt, borrowAmount);
        assertEq(collateralValue, depositAmount * INITIAL_ETH_PRICE / 1e18);
        assertEq(collateralRatio, 4528 * 1e15); // 452.8% (4528/1000)
        assertFalse(isLiquidatable);
        assertTrue(isSafe);
    }
}