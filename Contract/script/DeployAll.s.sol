// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import "../src/Lending.sol";
import "../src/MockUSD.sol";
import "../src/PriceOracle.sol";

contract DeployAll is Script {
    function run() external {
        // Handle private key with or without 0x prefix
        string memory privateKeyStr = vm.envString("PRIVATE_KEY");
        if (bytes(privateKeyStr).length == 64) {
            privateKeyStr = string(abi.encodePacked("0x", privateKeyStr));
        }
        uint256 deployerPrivateKey = vm.parseUint(privateKeyStr);
        address deployer = vm.addr(deployerPrivateKey);
        
        // Get parameters from environment variables or use defaults
        uint256 interestRate = vm.envOr("INTEREST_RATE", uint256(10000000000000000000)); // 10% = 10e18
        uint256 ltv = vm.envOr("LTV", uint256(500000000000000000)); // 50% = 0.5e18
        uint256 liquidationThreshold = vm.envOr("LIQUIDATION_THRESHOLD", uint256(1100000000000000000)); // 110% = 1.1e18
        uint256 initialEthPrice = vm.envOr("INITIAL_ETH_PRICE", uint256(2000e18)); // $2000 per ETH
        
        console.log("=== Deploying All Contracts ===");
        console.log("Deployer:", deployer);
        console.log("Deployer balance:", deployer.balance);
        console.log("Interest rate:", interestRate);
        console.log("LTV:", ltv);
        console.log("Liquidation threshold:", liquidationThreshold);
        console.log("Initial ETH price:", initialEthPrice);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Step 1: Deploy PriceOracle
        console.log("\n1. Deploying PriceOracle...");
        PriceOracle priceOracle = new PriceOracle();
        console.log("PriceOracle deployed at:", address(priceOracle));
        
        // Update ETH price if different from default
        if (initialEthPrice != 2000e18) {
            priceOracle.updatePrice(initialEthPrice);
            console.log("Updated ETH price to:", priceOracle.ethPrice());
        }
        
        // Step 2: Deploy MockUSD
        console.log("\n2. Deploying MockUSD...");
        MockUSD mockUSD = new MockUSD();
        console.log("MockUSD deployed at:", address(mockUSD));
        
        // Step 3: Deploy Lending contract
        console.log("\n3. Deploying Lending contract...");
        Lending lending = new Lending(
            address(mockUSD),
            address(priceOracle),
            interestRate,
            ltv,
            liquidationThreshold
        );
        console.log("Lending contract deployed at:", address(lending));
        
        // Step 4: Transfer MockUSD ownership to Lending contract
        console.log("\n4. Transferring MockUSD ownership...");
        mockUSD.transferOwnership(address(lending));
        console.log("MockUSD ownership transferred to Lending contract");
        
        vm.stopBroadcast();
        
        // Print summary
        console.log("\n=== Deployment Summary ===");
        console.log("PriceOracle:", address(priceOracle));
        console.log("MockUSD:", address(mockUSD));
        console.log("Lending:", address(lending));
        console.log("\n=== Contract Details ===");
        console.log("MockUSD name:", mockUSD.name());
        console.log("MockUSD symbol:", mockUSD.symbol());
        console.log("MockUSD total supply:", mockUSD.totalSupply());
        console.log("Lending interest rate:", lending.interestRate());
        console.log("Lending LTV:", lending.ltv());
        console.log("Lending liquidation threshold:", lending.liquidationThreshold());
        console.log("Current ETH price:", priceOracle.ethPrice());
        console.log("Lending owner:", lending.owner());
        console.log("MockUSD owner:", mockUSD.owner());
    }
}
