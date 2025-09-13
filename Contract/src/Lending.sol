// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "./MockUSD.sol";
import "./PriceOracle.sol";

/**
 * @title Lending
 * @dev Core lending protocol contract for ETH collateral and MockUSD borrowing
 * @notice This contract allows users to deposit ETH as collateral and borrow MockUSD
 */
contract Lending is ReentrancyGuard, Ownable, Pausable {

    // State Variables
    mapping(address => uint256) public collateralBalances; // ETH locked by each user
    mapping(address => uint256) public debtBalances; // MockUSD owed by each user
    mapping(address => uint256) public lastBorrowTime; // tracks when interest was last updated
    
    address public priceOracle; // reference to oracle contract
    uint256 public interestRate; // fixed APR (e.g., 10%)
    uint256 public ltv; // max borrow % (e.g., 50%)
    uint256 public liquidationThreshold; // e.g., 110% CR
    
    MockUSD public mockUSD; // MockUSD token contract
    
    // Constants
    uint256 public constant PRECISION = 1e18; // 18 decimal precision
    uint256 public constant MOCKUSD_DECIMALS = 6; // MockUSD uses 6 decimals
    uint256 public constant MOCKUSD_PRECISION = 1e6; // 6 decimal precision for MockUSD
    uint256 public constant DECIMAL_DIFF = 1e12; // Difference between 18 and 6 decimals (1e12)
    uint256 public constant SECONDS_PER_YEAR = 365 days;
    
    // Events
    event CollateralDeposited(address indexed user, uint256 amount);
    event CollateralWithdrawn(address indexed user, uint256 amount);
    event Borrowed(address indexed user, uint256 amount);
    event Repaid(address indexed user, uint256 amount);
    event Liquidated(address indexed user, address indexed liquidator, uint256 repayAmount, uint256 collateralSeized);
    event InterestAccrued(address indexed user, uint256 interestAmount);
    event OracleUpdated(address indexed newOracle);
    event InterestRateUpdated(uint256 newRate);
    event LTVUpdated(uint256 newLTV);
    event LiquidationThresholdUpdated(uint256 newThreshold);

    /**
     * @dev Constructor that initializes the lending contract
     * @param _mockUSD Address of the MockUSD token contract
     * @param _priceOracle Address of the price oracle contract
     * @param _interestRate Initial interest rate (e.g., 10% = 10000000000000000000)
     * @param _ltv Initial loan-to-value ratio (e.g., 50% = 500000000000000000)
     * @param _liquidationThreshold Initial liquidation threshold (e.g., 110% = 1100000000000000000)
     */
    constructor(
        address _mockUSD,
        address _priceOracle,
        uint256 _interestRate,
        uint256 _ltv,
        uint256 _liquidationThreshold
    ) Ownable(msg.sender) {
        require(_mockUSD != address(0), "Lending: MockUSD address cannot be zero");
        require(_priceOracle != address(0), "Lending: Oracle address cannot be zero");
        require(_ltv > 0 && _ltv < PRECISION, "Lending: Invalid LTV");
        require(_liquidationThreshold > _ltv, "Lending: Liquidation threshold must be greater than LTV");
        
        mockUSD = MockUSD(_mockUSD);
        priceOracle = _priceOracle;
        interestRate = _interestRate;
        ltv = _ltv;
        liquidationThreshold = _liquidationThreshold;
    }

    /**
     * @dev Deposit ETH as collateral
     * @notice Users can deposit ETH to increase their borrowing capacity
     */
    function depositCollateral() external payable nonReentrant whenNotPaused {
        require(msg.value > 0, "Lending: Must deposit ETH");
        
        collateralBalances[msg.sender] += msg.value;
        
        emit CollateralDeposited(msg.sender, msg.value);
    }

    /**
     * @dev Withdraw ETH collateral if position remains safe
     * @param amount Amount of ETH to withdraw
     */
    function withdrawCollateral(uint256 amount) external nonReentrant whenNotPaused {
        require(amount > 0, "Lending: Amount must be greater than zero");
        require(collateralBalances[msg.sender] >= amount, "Lending: Insufficient collateral");
        
        // Update interest before checking safety
        _updateInterest(msg.sender);
        
        // Check if withdrawal would make position unsafe
        require(_isPositionSafe(msg.sender, amount), "Lending: Withdrawal would make position unsafe");
        
        collateralBalances[msg.sender] -= amount;
        
        // Transfer ETH to user
        (bool success, ) = payable(msg.sender).call{value: amount}("");
        require(success, "Lending: ETH transfer failed");
        
        emit CollateralWithdrawn(msg.sender, amount);
    }

    /**
     * @dev Borrow MockUSD against ETH collateral
     * @param amountUSD Amount of MockUSD to borrow (with 18 decimals)
     */
    function borrow(uint256 amountUSD) external nonReentrant whenNotPaused {
        require(amountUSD > 0, "Lending: Amount must be greater than zero");
        
        // Update interest before borrowing
        _updateInterest(msg.sender);
        
        // Check LTV constraint
        require(_canBorrow(msg.sender, amountUSD), "Lending: Borrowing would exceed LTV limit");
        
        debtBalances[msg.sender] += amountUSD;
        lastBorrowTime[msg.sender] = block.timestamp;
        
        // Convert 18-decimal amount to 6-decimal MockUSD amount
        uint256 mockUSDAmount = _toMockUSDDecimals(amountUSD);
        
        // Mint MockUSD to user
        mockUSD.mint(msg.sender, mockUSDAmount);
        
        emit Borrowed(msg.sender, amountUSD);
    }

    /**
     * @dev Repay MockUSD debt
     * @param amountUSD Amount of MockUSD to repay (with 18 decimals)
     */
    function repay(uint256 amountUSD) external nonReentrant whenNotPaused {
        require(amountUSD > 0, "Lending: Amount must be greater than zero");
        
        // Convert 18-decimal amount to 6-decimal MockUSD amount for balance check
        uint256 mockUSDAmount = _toMockUSDDecimals(amountUSD);
        require(mockUSD.balanceOf(msg.sender) >= mockUSDAmount, "Lending: Insufficient MockUSD balance");
        require(debtBalances[msg.sender] >= amountUSD, "Lending: Repay amount exceeds debt");
        
        // Update interest before repaying
        _updateInterest(msg.sender);
        
        // Ensure we don't repay more than the debt
        uint256 actualRepayAmount = amountUSD > debtBalances[msg.sender] ? debtBalances[msg.sender] : amountUSD;
        
        debtBalances[msg.sender] -= actualRepayAmount;
        
        // Convert actual repay amount to 6-decimal MockUSD amount
        uint256 actualMockUSDAmount = _toMockUSDDecimals(actualRepayAmount);
        
        // Burn MockUSD from user
        mockUSD.burnFrom(msg.sender, actualMockUSDAmount);
        
        emit Repaid(msg.sender, actualRepayAmount);
    }

    /**
     * @dev Liquidate an undercollateralized position
     * @param user Address of the user to liquidate
     * @param repayAmount Amount of debt to repay (with 18 decimals)
     */
    function liquidate(address user, uint256 repayAmount) external nonReentrant whenNotPaused {
        require(user != address(0), "Lending: Cannot liquidate zero address");
        require(repayAmount > 0, "Lending: Repay amount must be greater than zero");
        require(debtBalances[user] > 0, "Lending: User has no debt");
        
        // Convert 18-decimal amount to 6-decimal MockUSD amount for balance check
        uint256 mockUSDAmount = _toMockUSDDecimals(repayAmount);
        require(mockUSD.balanceOf(msg.sender) >= mockUSDAmount, "Lending: Insufficient MockUSD balance");
        
        // Update interest before liquidation
        _updateInterest(user);
        
        // Check if position is liquidatable
        require(_isLiquidatable(user), "Lending: Position is not liquidatable");
        
        // Ensure we don't repay more than the debt
        uint256 actualRepayAmount = repayAmount > debtBalances[user] ? debtBalances[user] : repayAmount;
        
        // Calculate collateral to seize
        uint256 collateralToSeize = _calculateCollateralToSeize(actualRepayAmount);
        
        // Cap the collateral to seize at the user's actual collateral balance
        // This prevents trying to seize more collateral than the user has
        if (collateralToSeize > collateralBalances[user]) {
            collateralToSeize = collateralBalances[user];
            // If we can't seize enough collateral, reduce the repay amount to match
            actualRepayAmount = _calculateRepayAmountFromCollateral(collateralToSeize);
        }
        
        require(collateralToSeize > 0, "Lending: Insufficient collateral to seize");
        
        // Update balances
        debtBalances[user] -= actualRepayAmount;
        collateralBalances[user] -= collateralToSeize;
        
        // Convert actual repay amount to 6-decimal MockUSD amount
        uint256 actualMockUSDAmount = _toMockUSDDecimals(actualRepayAmount);
        
        // Transfer MockUSD from liquidator and burn it
        mockUSD.burnFrom(msg.sender, actualMockUSDAmount);
        
        // Transfer ETH collateral to liquidator
        (bool success, ) = payable(msg.sender).call{value: collateralToSeize}("");
        require(success, "Lending: ETH transfer failed");
        
        emit Liquidated(user, msg.sender, actualRepayAmount, collateralToSeize);
    }

    /**
     * @dev Get comprehensive account data for a user
     * @param user Address of the user
     * @return collateral Amount of ETH collateral
     * @return debt Amount of MockUSD debt
     * @return collateralValue Value of collateral in MockUSD
     * @return collateralRatio Current collateral ratio
     * @return isLiquidatable Whether the position can be liquidated
     * @return isSafe Whether the position is safe (above liquidation threshold)
     */
    function getAccountData(address user) external view returns (
        uint256 collateral,
        uint256 debt,
        uint256 collateralValue,
        uint256 collateralRatio,
        bool isLiquidatable,
        bool isSafe
    ) {
        collateral = collateralBalances[user];
        debt = debtBalances[user];
        
        if (debt == 0) {
            collateralValue = 0;
            collateralRatio = type(uint256).max;
            isLiquidatable = false;
            isSafe = true;
        } else {
            // Get ETH price from oracle (simplified - in practice, you'd call the oracle)
            uint256 ethPrice = _getETHPrice();
            collateralValue = (collateral * ethPrice) / PRECISION;
            collateralRatio = (collateralValue * PRECISION) / debt;
            isLiquidatable = collateralRatio < liquidationThreshold;
            isSafe = collateralRatio >= liquidationThreshold;
        }
    }

    /**
     * @dev Update interest for a user's debt
     * @param user Address of the user
     */
    function _updateInterest(address user) internal {
        if (debtBalances[user] == 0 || lastBorrowTime[user] == 0) {
            return;
        }
        
        uint256 timeElapsed = block.timestamp - lastBorrowTime[user];
        if (timeElapsed == 0) {
            return;
        }
        
        // Calculate interest: debt * interestRate * timeElapsed / (PRECISION * SECONDS_PER_YEAR)
        uint256 interestAmount = debtBalances[user]
            * interestRate
            * timeElapsed
            / PRECISION
            / SECONDS_PER_YEAR;
        
        if (interestAmount > 0) {
            debtBalances[user] += interestAmount;
            emit InterestAccrued(user, interestAmount);
        }
        
        lastBorrowTime[user] = block.timestamp;
    }

    /**
     * @dev Check if a position is safe after a potential withdrawal
     * @param user Address of the user
     * @param withdrawalAmount Amount of ETH to withdraw
     * @return True if position remains safe
     */
    function _isPositionSafe(address user, uint256 withdrawalAmount) internal view returns (bool) {
        if (debtBalances[user] == 0) {
            return true;
        }
        
        uint256 remainingCollateral = collateralBalances[user] - withdrawalAmount;
        uint256 ethPrice = _getETHPrice();
        uint256 collateralValue = (remainingCollateral * ethPrice) / PRECISION;
        uint256 collateralRatio = (collateralValue * PRECISION) / debtBalances[user];
        
        return collateralRatio >= liquidationThreshold;
    }

    /**
     * @dev Check if a user can borrow a certain amount
     * @param user Address of the user
     * @param amount Amount to borrow
     * @return True if borrowing is allowed
     */
    function _canBorrow(address user, uint256 amount) internal view returns (bool) {
        if (collateralBalances[user] == 0) {
            return false;
        }
        
        uint256 ethPrice = _getETHPrice();
        uint256 collateralValue = (collateralBalances[user] * ethPrice) / PRECISION;
        uint256 maxBorrow = (collateralValue * ltv) / PRECISION;
        
        return debtBalances[user] + amount <= maxBorrow;
    }

    /**
     * @dev Check if a position is liquidatable
     * @param user Address of the user
     * @return True if position can be liquidated
     */
    function _isLiquidatable(address user) internal view returns (bool) {
        if (debtBalances[user] == 0) {
            return false;
        }
        
        uint256 ethPrice = _getETHPrice();
        uint256 collateralValue = (collateralBalances[user] * ethPrice) / PRECISION;
        uint256 collateralRatio = (collateralValue * PRECISION) / debtBalances[user];
        
        return collateralRatio < liquidationThreshold;
    }

    /**
     * @dev Calculate collateral to seize during liquidation
     * @param repayAmount Amount of debt being repaid
     * @return Amount of collateral to seize
     */
    function _calculateCollateralToSeize(uint256 repayAmount) internal view returns (uint256) {
        uint256 ethPrice = _getETHPrice();
        uint256 collateralValue = (repayAmount * PRECISION) / ethPrice;
        // No liquidation bonus - liquidator gets exactly the collateral value of the repaid amount
        return collateralValue;
    }

    /**
     * @dev Calculate repay amount from collateral amount
     * @param collateralAmount Amount of collateral to seize
     * @return Amount of debt that can be repaid with this collateral
     */
    function _calculateRepayAmountFromCollateral(uint256 collateralAmount) internal view returns (uint256) {
        uint256 ethPrice = _getETHPrice();
        uint256 repayAmount = (collateralAmount * ethPrice) / PRECISION;
        return repayAmount;
    }

    /**
     * @dev Get ETH price from oracle
     * @return ETH price in MockUSD (with 18 decimals)
     */
    function _getETHPrice() internal view returns (uint256) {
        return PriceOracle(priceOracle).getPrice();
    }

    /**
     * @dev Convert 18-decimal amount to 6-decimal MockUSD amount
     * @param amount18 Amount with 18 decimals
     * @return Amount with 6 decimals for MockUSD
     */
    function _toMockUSDDecimals(uint256 amount18) internal pure returns (uint256) {
        return amount18 / DECIMAL_DIFF;
    }

    /**
     * @dev Convert 6-decimal MockUSD amount to 18-decimal amount
     * @param amount6 Amount with 6 decimals
     * @return Amount with 18 decimals
     */
    function _fromMockUSDDecimals(uint256 amount6) internal pure returns (uint256) {
        return amount6 * DECIMAL_DIFF;
    }

    // Admin functions

    /**
     * @dev Update the price oracle address
     * @param newOracle Address of the new oracle
     */
    function updateOracle(address newOracle) external onlyOwner {
        require(newOracle != address(0), "Lending: Oracle address cannot be zero");
        priceOracle = newOracle;
        emit OracleUpdated(newOracle);
    }

    /**
     * @dev Update the interest rate
     * @param newRate New interest rate (with 18 decimals)
     */
    function updateInterestRate(uint256 newRate) external onlyOwner {
        require(newRate <= PRECISION, "Lending: Interest rate cannot exceed 100%");
        interestRate = newRate;
        emit InterestRateUpdated(newRate);
    }

    /**
     * @dev Update the loan-to-value ratio
     * @param newLTV New LTV ratio (with 18 decimals)
     */
    function updateLTV(uint256 newLTV) external onlyOwner {
        require(newLTV > 0 && newLTV < PRECISION, "Lending: Invalid LTV");
        require(newLTV < liquidationThreshold, "Lending: LTV must be less than liquidation threshold");
        ltv = newLTV;
        emit LTVUpdated(newLTV);
    }

    /**
     * @dev Update the liquidation threshold
     * @param newThreshold New liquidation threshold (with 18 decimals)
     */
    function updateLiquidationThreshold(uint256 newThreshold) external onlyOwner {
        require(newThreshold > ltv, "Lending: Liquidation threshold must be greater than LTV");
        liquidationThreshold = newThreshold;
        emit LiquidationThresholdUpdated(newThreshold);
    }

    /**
     * @dev Pause the contract
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @dev Unpause the contract
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    /**
     * @dev Emergency function to withdraw ETH (only owner)
     * @notice This should only be used in extreme emergencies
     */
    function emergencyWithdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "Lending: No ETH to withdraw");
        
        (bool success, ) = payable(owner()).call{value: balance}("");
        require(success, "Lending: ETH transfer failed");
    }

    // Receive function to accept ETH
    receive() external payable {
        // Allow direct ETH deposits
    }
}
