# DeFi Lending Protocol

**A decentralized lending protocol that allows users to deposit ETH as collateral and borrow MockUSD tokens.**

## Protocol Overview

This lending protocol enables users to:
- **Deposit ETH** as collateral to increase borrowing capacity
- **Borrow MockUSD** against their ETH collateral
- **Repay debt** with MockUSD tokens
- **Withdraw collateral** when position remains safe
- **Liquidate undercollateralized positions** (anyone can liquidate)

## Key Features

### 🔒 **Collateralized Lending**
- ETH serves as collateral for MockUSD loans
- Configurable Loan-to-Value (LTV) ratio
- Real-time collateral ratio monitoring

### 💰 **Interest System**
- Time-based interest accrual
- Annual Percentage Rate (APR) configuration
- Interest compounds on existing debt

### ⚡ **Liquidation Mechanism**
- Automatic liquidation when collateral ratio falls below threshold
- Partial liquidation support
- Anyone can liquidate undercollateralized positions
- No liquidation bonus (1:1 collateral to debt ratio)

### 🎯 **User-Friendly Features**
- MockUSD faucet for easy testing
- Comprehensive account data queries
- Pausable contract for emergency situations
- Reentrancy protection

## Smart Contracts

### `Lending.sol`
Core lending protocol contract handling:
- Collateral deposits/withdrawals
- Borrowing and repayment
- Interest calculations
- Liquidation logic
- Account data queries

### `MockUSD.sol`
ERC-20 token contract for borrowing:
- 6 decimal precision
- Mintable by owner
- Faucet function for testing
- Burn functionality for repayments

### `PriceOracle.sol`
Price feed contract for ETH/USD:
- Configurable ETH price
- Owner-controlled price updates
- 18 decimal precision

## Protocol Parameters

- **Interest Rate**: Configurable APR (default: 10%)
- **LTV Ratio**: Maximum borrowing percentage (default: 50%)
- **Liquidation Threshold**: Minimum collateral ratio (default: 110%)
- **Precision**: 18 decimals for calculations
- **MockUSD Decimals**: 6 decimals

## Usage Examples

### For Borrowers
```solidity
// 1. Get MockUSD from faucet
mockUSD.faucet();

// 2. Deposit ETH as collateral
lending.depositCollateral{value: 1 ether}();

// 3. Borrow MockUSD
lending.borrow(1000e18); // Borrow $1000

// 4. Repay debt
lending.repay(500e18); // Repay $500
```

### For Liquidators
```solidity
// Liquidate undercollateralized position
lending.liquidate(userAddress, 1000e18); // Repay $1000 of user's debt
```

## Security Features

- **ReentrancyGuard**: Prevents reentrancy attacks
- **Pausable**: Emergency pause functionality
- **Access Control**: Owner-only admin functions
- **Input Validation**: Comprehensive parameter checks
- **Safe Math**: Built-in overflow protection

## Development

Built with **Foundry** - a blazing fast, portable and modular toolkit for Ethereum application development.

### Foundry Tools

-   **Forge**: Ethereum testing framework (like Truffle, Hardhat and DappTools).
-   **Cast**: Swiss army knife for interacting with EVM smart contracts, sending transactions and getting chain data.
-   **Anvil**: Local Ethereum node, akin to Ganache, Hardhat Network.
-   **Chisel**: Fast, utilitarian, and verbose solidity REPL.

## Documentation

https://book.getfoundry.sh/

## Usage

### Build

```shell
$ forge build
```

### Test

```shell
$ forge test
```

### Format

```shell
$ forge fmt
```

### Gas Snapshots

```shell
$ forge snapshot
```

### Anvil

```shell
$ anvil
```

### Deploy

```shell
$ forge script script/Counter.s.sol:CounterScript --rpc-url <your_rpc_url> --private-key <your_private_key>
```

### Cast

```shell
$ cast <subcommand>
```

### Help

```shell
$ forge --help
$ anvil --help
$ cast --help
```
