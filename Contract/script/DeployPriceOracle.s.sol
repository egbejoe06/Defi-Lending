// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/PriceOracle.sol";

contract DeployPriceOracle is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying PriceOracle with account:", deployer);
        console.log("Account balance:", deployer.balance);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy PriceOracle
        PriceOracle priceOracle = new PriceOracle();
        
        console.log("PriceOracle deployed at:", address(priceOracle));
        console.log("Initial ETH price:", priceOracle.ethPrice());
        
        vm.stopBroadcast();
    }
}
