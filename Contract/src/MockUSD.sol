// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract MockUSD is ERC20, Ownable {
    constructor() ERC20("Mock USD", "MUSD") Ownable(msg.sender) {
        _mint(msg.sender, 1000000 * 10**6); // 1M tokens
    }
    
    function decimals() public pure override returns (uint8) {
        return 6;
    }
    
    function mint(address to, uint256 amount) external onlyOwner {
        _mint(to, amount);
    }
    
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }
    
    function burnFrom(address account, uint256 amount) external {
        _spendAllowance(account, msg.sender, amount);
        _burn(account, amount);
    }
    
    // Faucet function for testing - allows users to get free MockUSD
    function faucet() external {
        require(balanceOf(msg.sender) == 0, "MockUSD: User already has tokens");
        _mint(msg.sender, 10000 * 10**6); // Give 10,000 MockUSD
    }
}