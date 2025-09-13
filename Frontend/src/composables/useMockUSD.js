import { ref, computed } from 'vue'
import { useContract } from './useContract'
import { useWallet } from './useWallet'
import MockUSDABI from '../contract/Mock.json'

export function useMockUSD(contractAddress, options = {}) {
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
  } = useContract(contractAddress, MockUSDABI.abi, options)

  // MockUSD-specific reactive state
  const balance = ref('0')
  const name = ref('')
  const symbol = ref('')
  const decimals = ref(6)

  // Computed properties
  const hasBalance = computed(() => {
    return balance.value && parseFloat(balance.value) > 0
  })

  const formattedBalance = computed(() => {
    // Use default decimals if NaN
    const safeDecimals = isNaN(decimals.value) ? 6 : decimals.value
    return formatTokenAmount(balance.value, safeDecimals)
  })

  // MockUSD-specific methods
  const transfer = async (to, amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for transfer operations')
    }

    try {
      const tx = await write('transfer', [to, parseTokenAmount(amount, decimals.value)], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error transferring tokens:', err)
      throw err
    }
  }

  const transferFrom = async (from, to, amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for transferFrom operations')
    }

    try {
      const tx = await write('transferFrom', [from, to, parseTokenAmount(amount, decimals.value)], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error transferring tokens from:', err)
      throw err
    }
  }

  const approve = async (spender, amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for approve operations')
    }

    try {
      const tx = await write('approve', [spender, parseTokenAmount(amount, decimals.value)], options)
      return tx
    } catch (err) {
      console.error('Error approving tokens:', err)
      throw err
    }
  }

  const mint = async (to, amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for mint operations')
    }

    try {
      const tx = await write('mint', [to, parseTokenAmount(amount, decimals.value)], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error minting tokens:', err)
      throw err
    }
  }

  const burn = async (amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for burn operations')
    }

    try {
      const tx = await write('burn', [parseTokenAmount(amount, decimals.value)], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error burning tokens:', err)
      throw err
    }
  }

  const burnFrom = async (account, amount, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for burnFrom operations')
    }

    try {
      const tx = await write('burnFrom', [account, parseTokenAmount(amount, decimals.value)], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error burning tokens from account:', err)
      throw err
    }
  }

  const faucet = async (options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for faucet operations')
    }

    try {
      const tx = await write('faucet', [], options)
      await refreshBalance()
      return tx
    } catch (err) {
      console.error('Error using faucet:', err)
      throw err
    }
  }

  // Read-only methods
  const getBalance = async (address = null) => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const addr = address || account.value
      if (!addr) {
        throw new Error('No address provided')
      }

      const balance = await read('balanceOf', [addr])
      return balance
    } catch (err) {
      console.error('Error getting balance:', err)
      throw err
    }
  }

  const getAllowance = async (owner, spender) => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const allowance = await read('allowance', [owner, spender])
      return allowance
    } catch (err) {
      console.error('Error getting allowance:', err)
      throw err
    }
  }


  const getName = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const nameValue = await read('name')
      return nameValue
    } catch (err) {
      console.error('Error getting name:', err)
      throw err
    }
  }

  const getSymbol = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const symbolValue = await read('symbol')
      return symbolValue
    } catch (err) {
      console.error('Error getting symbol:', err)
      throw err
    }
  }

  const getDecimals = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const decimalsValue = await read('decimals')
      return decimalsValue
    } catch (err) {
      console.error('Error getting decimals:', err)
      throw err
    }
  }



  // Refresh methods
  const refreshBalance = async () => {
    if (!account.value || !isContractReady.value) return

    try {
      const balanceValue = await getBalance()
      // Format the balance to handle BigInt values properly
      // Ensure decimals is a valid number
      const safeDecimals = isNaN(decimals.value) ? 6 : Number(decimals.value)
      balance.value = formatTokenAmount(balanceValue, safeDecimals)
    } catch (err) {
      console.error('Error refreshing balance:', err)
    }
  }

  const refreshTokenInfo = async () => {
    if (!isContractReady.value) return

    try {
      const [nameValue, symbolValue, decimalsValue] = await Promise.all([
        getName(),
        getSymbol(),
        getDecimals()
      ])

      name.value = nameValue
      symbol.value = symbolValue
      // Ensure decimals is a valid number, fallback to 6 if invalid
      const parsedDecimals = Number(decimalsValue)
      decimals.value = isNaN(parsedDecimals) ? 6 : parsedDecimals
    } catch (err) {
      console.error('Error refreshing token info:', err)
    }
  }

  const refreshAll = async () => {
    await Promise.all([
      refreshBalance(),
      refreshTokenInfo()
    ])
  }

  // Event listeners
  const onTransfer = (callback) => {
    return listenToEvent('Transfer', callback)
  }

  const onApproval = (callback) => {
    return listenToEvent('Approval', callback)
  }


  // Utility methods
  const formatAmount = (amount) => {
    return formatTokenAmount(amount, decimals.value)
  }

  const parseAmount = (amount) => {
    return parseTokenAmount(amount, decimals.value)
  }

  const canBurn = computed(() => {
    return hasSigner.value
  })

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

    // MockUSD-specific state
    balance,
    name,
    symbol,
    decimals,

    // Computed
    hasBalance,
    formattedBalance,
    canBurn,

    // Methods
    transfer,
    transferFrom,
    approve,
    mint,
    burn,
    burnFrom,
    faucet,
    getBalance,
    getAllowance,
    getName,
    getSymbol,
    getDecimals,
    refreshBalance,
    refreshTokenInfo,
    refreshAll,

    // Event listeners
    onTransfer,
    onApproval,

    // Utilities
    formatAmount,
    parseAmount,
    formatTokenAmount,
    parseTokenAmount
  }
}

// Factory function for creating MockUSD contract instances
export function createMockUSDContract(contractAddress, options = {}) {
  return useMockUSD(contractAddress, options)
}
