// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title PriceOracle
 * @dev Simple price oracle for ETH/USD price
 * @notice This is a mock oracle for development purposes
 */
contract PriceOracle is Ownable {
    uint256 public ethPrice = 4528 * 1e18; // $2000 per ETH with 18 decimals
    uint256 public lastUpdateTime;
    
    event PriceUpdated(uint256 newPrice, uint256 timestamp);
    
    constructor() Ownable(msg.sender) {
        lastUpdateTime = block.timestamp;
    }
    
    /**
     * @dev Update ETH price
     * @param newPrice New ETH price in USD (with 18 decimals)
     */
    function updatePrice(uint256 newPrice) external onlyOwner {
        require(newPrice > 0, "PriceOracle: Price must be greater than zero");
        ethPrice = newPrice;
        lastUpdateTime = block.timestamp;
        emit PriceUpdated(newPrice, block.timestamp);
    }
    
    /**
     * @dev Get current ETH price
     * @return Current ETH price in USD (with 18 decimals)
     */
    function getPrice() external view returns (uint256) {
        return ethPrice;
    }
}
