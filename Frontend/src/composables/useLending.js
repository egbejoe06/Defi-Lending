import { ref, computed } from 'vue'
import { useContract } from './useContract'
import { useWallet } from './useWallet'
import { usePriceOracle } from './usePriceOracle'
import LendingABI from '../contract/Lending.json'
import { CONTRACT_ADDRESSES } from '../config/contract.js'

export function useLending(contractAddress, options = {}) {
  const { account, isConnected } = useWallet()
  
  // Initialize the base contract composable
  const {
    contract,
    isLoading,
    error,
    transactionStatus,
    gasEstimate,
    isContractReady,
    hasSigner,
    read,
    write,
    getEvents,
    listenToEvent,
    formatTokenAmount,
    parseTokenAmount
  } = useContract(contractAddress, LendingABI.abi, options)

  // Initialize PriceOracle for ETH price
  const {
    ethPrice: oracleEthPrice,
    getPrice: getOraclePrice,
    refreshAll: refreshOracleData,
    isContractReady: isOracleReady
  } = usePriceOracle(CONTRACT_ADDRESSES.PriceOracle, options)

  // Lending-specific reactive state
  const collateralBalance = ref('0')
  const debtBalance = ref('0')
  const accountData = ref(null)
  const ethPrice = ref('0')
  const interestRate = ref('0')
  const ltv = ref('0')
  const liquidationThreshold = ref('0')
  
  // Raw values for calculations (decimal format)
  const ltvRaw = ref('0')
  const liquidationThresholdRaw = ref('0')

  // Computed properties
  const hasCollateral = computed(() => {
    return collateralBalance.value && parseFloat(collateralBalance.value) > 0
  })

  const hasDebt = computed(() => {
    return debtBalance.value && parseFloat(debtBalance.value) > 0
  })

  const collateralValueUSD = computed(() => {
    if (!hasCollateral.value || !ethPrice.value) return '0'
    const collateral = parseFloat(collateralBalance.value)
    const price = parseFloat(ethPrice.value)
    return (collateral * price).toFixed(6)
  })

  const maxBorrowAmount = computed(() => {
    if (!collateralValueUSD.value || !ltvRaw.value) return '0'
    const value = parseFloat(collateralValueUSD.value)
    const ltvRatio = parseFloat(ltvRaw.value) // LTV is already in decimal format (0.5 = 50%)
    return (value * ltvRatio).toFixed(6)
  })

  const isPositionSafe = computed(() => {
    if (!hasDebt.value || !collateralValueUSD.value || !liquidationThresholdRaw.value) return true
    const debt = parseFloat(debtBalance.value)
    const collateral = parseFloat(collateralValueUSD.value)
    const threshold = parseFloat(liquidationThresholdRaw.value) // Already in decimal format (1.1 = 110%)
    return collateral >= (debt * threshold)
  })

  // Lending-specific methods
  const depositCollateral = async (ethAmount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for deposit operations')
    }

    try {
      const tx = await write('depositCollateral', [], {
        value: parseTokenAmount(ethAmount, 18),
        ...options
      })
      await refreshAccountData()
      return tx
    } catch (err) {
      console.error('Error depositing collateral:', err)
      throw err
    }
  }

  const withdrawCollateral = async (ethAmount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for withdrawal operations')
    }

    try {
      const tx = await write('withdrawCollateral', [parseTokenAmount(ethAmount, 18)], options)
      await refreshAccountData()
      return tx
    } catch (err) {
      console.error('Error withdrawing collateral:', err)
      throw err
    }
  }

  const borrow = async (usdAmount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for borrow operations')
    }

    try {
      // The contract expects 18-decimal amounts for borrow function
      const tx = await write('borrow', [parseTokenAmount(usdAmount, 18)], options)
      await refreshAccountData()
      return tx
    } catch (err) {
      console.error('Error borrowing:', err)
      throw err
    }
  }

  const repay = async (usdAmount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for repay operations')
    }

    try {
      // First, we need to approve the lending contract to burn MockUSD tokens
      // Import MockUSD contract for approval
      const { useMockUSD } = await import('./useMockUSD')
      const { CONTRACT_ADDRESSES } = await import('../config/contract.js')
      
      const mockUSDContract = useMockUSD(CONTRACT_ADDRESSES.MockUSD)
      
      // Convert to 6-decimal MockUSD amount for approval
      const mockUSDAmount = formatTokenAmount(parseTokenAmount(usdAmount, 18), 6)
      
      console.log('Approving MockUSD for lending contract...', {
        amount: mockUSDAmount,
        lendingContract: contractAddress
      })
      
      // Approve the lending contract to burn the required amount
      await mockUSDContract.approve(contractAddress, mockUSDAmount)
      
      console.log('Approval successful, proceeding with repay...')
      
      // Now proceed with the repay
      const tx = await write('repay', [parseTokenAmount(usdAmount, 18)], options)
      await refreshAccountData()
      return tx
    } catch (err) {
      console.error('Error repaying:', err)
      
      // Provide more specific error messages
      if (err.message && err.message.includes('InsufficientBalance')) {
        throw new Error('Insufficient MockUSD balance. Please get more MockUSD tokens from the faucet first.')
      } else if (err.message && err.message.includes('execution reverted')) {
        throw new Error('Transaction failed. This usually means insufficient MockUSD balance or the repay amount exceeds your debt.')
      }
      
      throw err
    }
  }

  const liquidate = async (userAddress, repayAmount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for liquidation operations')
    }

    try {
      // The contract expects 18-decimal amounts for liquidate function
      const tx = await write('liquidate', [userAddress, parseTokenAmount(repayAmount, 18)], options)
      return tx
    } catch (err) {
      console.error('Error liquidating:', err)
      throw err
    }
  }

  // Read-only methods
  const getAccountData = async (userAddress = null) => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const address = userAddress || account.value
      if (!address) {
        throw new Error('No address provided')
      }

      const data = await read('getAccountData', [address])
      return data
    } catch (err) {
      console.error('Error getting account data:', err)
      throw err
    }
  }

  const getETHPrice = async () => {
    if (!isOracleReady.value) {
      throw new Error('PriceOracle is not ready')
    }

    try {
      const price = await getOraclePrice()
      return price
    } catch (err) {
      console.error('Error getting ETH price:', err)
      throw err
    }
  }

  const getInterestRate = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const rate = await read('interestRate')
      return rate
    } catch (err) {
      console.error('Error getting interest rate:', err)
      throw err
    }
  }

  const getLTV = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const ltvValue = await read('ltv')
      return ltvValue
    } catch (err) {
      console.error('Error getting LTV:', err)
      throw err
    }
  }

  const getLiquidationThreshold = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const threshold = await read('liquidationThreshold')
      return threshold
    } catch (err) {
      console.error('Error getting liquidation threshold:', err)
      throw err
    }
  }

  // Refresh methods
  const refreshAccountData = async () => {
    if (!account.value || !isContractReady.value) return

    try {
      const data = await getAccountData()
      accountData.value = data
      // getAccountData returns a tuple wrapped in a result object: (collateral, debt, collateralValue, collateralRatio, isLiquidatable, isSafe)
      console.log('Account data from contract:', data)
      
      // Extract the actual tuple from the result object
      const tupleData = data.result || data
      console.log('Tuple data:', tupleData)
      
      collateralBalance.value = formatTokenAmount(tupleData[0], 18) // collateral
      debtBalance.value = formatTokenAmount(tupleData[1], 18) // debt (stored in 18 decimals)
      console.log('Formatted collateral balance:', collateralBalance.value)
      console.log('Formatted debt balance:', debtBalance.value)
    } catch (err) {
      console.error('Error refreshing account data:', err)
    }
  }

  const refreshContractData = async () => {
    if (!isContractReady.value || !isOracleReady.value) return

    try {
      // Refresh oracle data first
      await refreshOracleData()
      
      const [rate, ltvValue, threshold] = await Promise.all([
        getInterestRate(),
        getLTV(),
        getLiquidationThreshold()
      ])

      // Use the price from oracle
      ethPrice.value = oracleEthPrice.value
      interestRate.value = formatTokenAmount(rate, 18)
      
      // Store raw values for calculations (decimal format)
      ltvRaw.value = formatTokenAmount(ltvValue, 18)
      liquidationThresholdRaw.value = formatTokenAmount(threshold, 18)
      
      // Convert LTV and liquidation threshold to percentages for display
      ltv.value = (parseFloat(ltvRaw.value) * 100).toFixed(2)
      liquidationThreshold.value = (parseFloat(liquidationThresholdRaw.value) * 100).toFixed(2)
    } catch (err) {
      console.error('Error refreshing contract data:', err)
    }
  }

  const refreshAll = async () => {
    await Promise.all([
      refreshAccountData(),
      refreshContractData()
    ])
  }

  // Event listeners
  const onCollateralDeposited = (callback) => {
    return listenToEvent('CollateralDeposited', callback)
  }

  const onCollateralWithdrawn = (callback) => {
    return listenToEvent('CollateralWithdrawn', callback)
  }

  const onBorrowed = (callback) => {
    return listenToEvent('Borrowed', callback)
  }

  const onRepaid = (callback) => {
    return listenToEvent('Repaid', callback)
  }

  const onLiquidated = (callback) => {
    return listenToEvent('Liquidated', callback)
  }

  const onInterestAccrued = (callback) => {
    return listenToEvent('InterestAccrued', callback)
  }

  // Utility methods
  const calculateMaxBorrow = (collateralAmount) => {
    if (!ethPrice.value || !ltvRaw.value) return '0'
    const collateral = parseFloat(collateralAmount)
    const price = parseFloat(ethPrice.value)
    const ltvRatio = parseFloat(ltvRaw.value) // Already in decimal format (0.5 = 50%)
    return (collateral * price * ltvRatio).toFixed(6)
  }

  const calculateCollateralNeeded = (borrowAmount) => {
    if (!ethPrice.value || !ltvRaw.value) return '0'
    const borrow = parseFloat(borrowAmount)
    const price = parseFloat(ethPrice.value)
    const ltvRatio = parseFloat(ltvRaw.value) // Already in decimal format (0.5 = 50%)
    return (borrow / (price * ltvRatio)).toFixed(6)
  }

  const isLiquidatable = (userAddress) => {
    // This would need to be implemented based on the contract's liquidation logic
    // For now, return false as a placeholder
    return false
  }

  return {
    // State
    contract,
    isLoading,
    error,
    transactionStatus,
    gasEstimate,
    isContractReady,
    hasSigner,
    account,

    // Lending-specific state
    collateralBalance,
    debtBalance,
    accountData,
    ethPrice,
    interestRate,
    ltv,
    liquidationThreshold,

    // Computed
    hasCollateral,
    hasDebt,
    collateralValueUSD,
    maxBorrowAmount,
    isPositionSafe,

    // Methods
    depositCollateral,
    withdrawCollateral,
    borrow,
    repay,
    liquidate,
    getAccountData,
    getETHPrice,
    getInterestRate,
    getLTV,
    getLiquidationThreshold,
    refreshAccountData,
    refreshContractData,
    refreshAll,

    // Event listeners
    onCollateralDeposited,
    onCollateralWithdrawn,
    onBorrowed,
    onRepaid,
    onLiquidated,
    onInterestAccrued,

    // Utilities
    calculateMaxBorrow,
    calculateCollateralNeeded,
    isLiquidatable,
    formatTokenAmount,
    parseTokenAmount
  }
}

// Factory function for creating lending contract instances
export function createLendingContract(contractAddress, options = {}) {
  return useLending(contractAddress, options)
}
