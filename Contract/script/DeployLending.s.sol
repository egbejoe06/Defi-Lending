// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/Lending.sol";
import "../src/MockUSD.sol";
import "../src/PriceOracle.sol";

contract DeployLending is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying Lending contract with account:", deployer);
        console.log("Account balance:", deployer.balance);
        
        // Get contract addresses from environment variables
        address mockUSDAddress = vm.envAddress("MOCKUSD_ADDRESS");
        address priceOracleAddress = vm.envAddress("PRICE_ORACLE_ADDRESS");
        
        require(mockUSDAddress != address(0), "MockUSD address not provided");
        require(priceOracleAddress != address(0), "PriceOracle address not provided");
        
        // Get parameters from environment variables or use defaults
        uint256 interestRate = 10000000000000000000; // 10% = 10e18
        uint256 ltv = 500000000000000000; // 50% = 0.5e18
        uint256 liquidationThreshold = 1100000000000000000; // 110% = 1.1e18
        
        // Try to get values from environment variables
        try vm.envUint("INTEREST_RATE") returns (uint256 val) {
            interestRate = val;
        } catch {}
        
        try vm.envUint("LTV") returns (uint256 val) {
            ltv = val;
        } catch {}
        
        try vm.envUint("LIQUIDATION_THRESHOLD") returns (uint256 val) {
            liquidationThreshold = val;
        } catch {}
        
        console.log("MockUSD address:", mockUSDAddress);
        console.log("PriceOracle address:", priceOracleAddress);
        console.log("Interest rate:", interestRate);
        console.log("LTV:", ltv);
        console.log("Liquidation threshold:", liquidationThreshold);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy Lending contract
        Lending lending = new Lending(
            mockUSDAddress,
            priceOracleAddress,
            interestRate,
            ltv,
            liquidationThreshold
        );
        
        console.log("Lending contract deployed at:", address(lending));
        console.log("Lending owner:", lending.owner());
        console.log("MockUSD contract:", address(lending.mockUSD()));
        console.log("Price oracle:", lending.priceOracle());
        console.log("Interest rate:", lending.interestRate());
        console.log("LTV:", lending.ltv());
        console.log("Liquidation threshold:", lending.liquidationThreshold());
        
        // Transfer MockUSD ownership to Lending contract
        console.log("\n=== Transferring MockUSD Ownership ===");
        MockUSD mockUSD = MockUSD(mockUSDAddress);
        console.log("Current MockUSD owner:", mockUSD.owner());
        mockUSD.transferOwnership(address(lending));
        console.log("New MockUSD owner:", mockUSD.owner());
        console.log("Lending contract can now mint/burn MockUSD tokens");
        
        vm.stopBroadcast();
    }
}
