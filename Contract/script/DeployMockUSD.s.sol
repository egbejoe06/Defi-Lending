// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/MockUSD.sol";

contract DeployMockUSD is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);
        
        console.log("Deploying MockUSD with account:", deployer);
        console.log("Account balance:", deployer.balance);
        
        vm.startBroadcast(deployerPrivateKey);
        
        // Deploy MockUSD
        MockUSD mockUSD = new MockUSD();
        
        console.log("MockUSD deployed at:", address(mockUSD));
        console.log("MockUSD name:", mockUSD.name());
        console.log("MockUSD symbol:", mockUSD.symbol());
        console.log("MockUSD decimals:", mockUSD.decimals());
        console.log("Initial supply:", mockUSD.totalSupply());
        console.log("Deployer balance:", mockUSD.balanceOf(deployer));
        
        vm.stopBroadcast();
    }
}
