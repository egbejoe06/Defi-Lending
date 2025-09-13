import { ref, computed } from 'vue'
import { useContract } from './useContract'
import { useWallet } from './useWallet'
import PriceOracleABI from '../contract/PriceOracle.json'

export function usePriceOracle(contractAddress, options = {}) {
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
  } = useContract(contractAddress, PriceOracleABI.abi, options)

  // PriceOracle-specific reactive state
  const ethPrice = ref('0')
  const lastUpdateTime = ref(0)

  // Computed properties
  const hasPrice = computed(() => {
    return ethPrice.value && parseFloat(ethPrice.value) > 0
  })

  const formattedPrice = computed(() => {
    return formatTokenAmount(ethPrice.value, 18)
  })

  const lastUpdateDate = computed(() => {
    if (!lastUpdateTime.value) return null
    return new Date(Number(lastUpdateTime.value) * 1000)
  })

  const timeSinceUpdate = computed(() => {
    if (!lastUpdateTime.value) return null
    const now = Math.floor(Date.now() / 1000)
    return now - Number(lastUpdateTime.value)
  })

  const isPriceStale = computed(() => {
    if (!timeSinceUpdate.value) return false
    // Consider price stale if older than 1 hour
    return timeSinceUpdate.value > 3600
  })

  // PriceOracle-specific methods
  const updatePrice = async (newPrice, options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for price update operations')
    }

    try {
      const tx = await write('updatePrice', [parseTokenAmount(newPrice, 18)], options)
      await refreshPriceData()
      return tx
    } catch (err) {
      console.error('Error updating price:', err)
      throw err
    }
  }


  // Read-only methods
  const getPrice = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const price = await read('getPrice')
      return price
    } catch (err) {
      console.error('Error getting price:', err)
      throw err
    }
  }

  const getETHPrice = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const price = await read('ethPrice')
      return price
    } catch (err) {
      console.error('Error getting ETH price:', err)
      throw err
    }
  }

  const getLastUpdateTime = async () => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const time = await read('lastUpdateTime')
      return time
    } catch (err) {
      console.error('Error getting last update time:', err)
      throw err
    }
  }


  // Refresh methods
  const refreshPriceData = async () => {
    if (!isContractReady.value) return

    try {
      const [price, updateTime] = await Promise.all([
        getPrice(),
        getLastUpdateTime()
      ])

      ethPrice.value = formatTokenAmount(price, 18)
      lastUpdateTime.value = Number(updateTime)
    } catch (err) {
      console.error('Error refreshing price data:', err)
    }
  }

  const refreshAll = async () => {
    await refreshPriceData()
  }

  // Event listeners
  const onPriceUpdated = (callback) => {
    return listenToEvent('PriceUpdated', callback)
  }


  // Utility methods
  const formatPrice = (price) => {
    return formatTokenAmount(price, 18)
  }

  const parsePrice = (price) => {
    return parseTokenAmount(price, 18)
  }


  // Price conversion utilities
  const convertETHToUSD = (ethAmount) => {
    if (!ethPrice.value) return '0'
    const eth = parseFloat(ethAmount)
    const price = parseFloat(ethPrice.value)
    return (eth * price).toFixed(6)
  }

  const convertUSDToETH = (usdAmount) => {
    if (!ethPrice.value) return '0'
    const usd = parseFloat(usdAmount)
    const price = parseFloat(ethPrice.value)
    return (usd / price).toFixed(6)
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

    // PriceOracle-specific state
    ethPrice,
    lastUpdateTime,

    // Computed
    hasPrice,
    formattedPrice,
    lastUpdateDate,
    timeSinceUpdate,
    isPriceStale,

    // Methods
    updatePrice,
    getPrice,
    getETHPrice,
    getLastUpdateTime,
    refreshPriceData,
    refreshAll,

    // Event listeners
    onPriceUpdated,

    // Utilities
    formatPrice,
    parsePrice,
    convertETHToUSD,
    convertUSDToETH,
    formatTokenAmount,
    parseTokenAmount
  }
}

// Factory function for creating PriceOracle contract instances
export function createPriceOracleContract(contractAddress, options = {}) {
  return usePriceOracle(contractAddress, options)
}
