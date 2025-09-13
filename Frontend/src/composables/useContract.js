import { ref, computed, watch } from 'vue'
import { ethers } from 'ethers'
import { useWallet } from './useWallet'

export function useContract(contractAddress, contractABI, options = {}) {
  const { provider, signer, isConnected, account } = useWallet()
  
  // Reactive state
  const contract = ref(null)
  const isLoading = ref(false)
  const error = ref(null)
  const transactionStatus = ref(null)
  const gasEstimate = ref(null)

  // Options with defaults
  const {
    autoConnect = true,
    watchProvider = true
  } = options

  // Computed properties
  const isContractReady = computed(() => {
    return contract.value !== null && isConnected.value
  })

  const hasSigner = computed(() => {
    return signer.value !== null
  })

  // Initialize contract
  const initializeContract = () => {
    console.log('🔄 Contract: Initializing contract...', {
      contractAddress,
      hasABI: !!contractABI,
      hasSigner: !!signer.value,
      hasProvider: !!provider.value,
      isConnected: isConnected.value
    })
    
    if (!contractAddress || !contractABI) {
      console.error('❌ Contract: Missing contract address or ABI')
      error.value = 'Contract address and ABI are required'
      return false
    }

    try {
      if (signer.value) {
        // Use signer for write operations
        console.log('🔄 Contract: Using signer for contract creation')
        contract.value = new ethers.Contract(contractAddress, contractABI, signer.value)
      } else if (provider.value) {
        // Use provider for read-only operations
        console.log('🔄 Contract: Using provider for contract creation')
        contract.value = new ethers.Contract(contractAddress, contractABI, provider.value)
      } else {
        console.error('❌ Contract: No provider or signer available')
        error.value = 'No provider or signer available'
        return false
      }
      
      console.log('✅ Contract: Contract created successfully', contract.value)
      error.value = null
      return true
    } catch (err) {
      console.error('❌ Contract: Error initializing contract:', err)
      error.value = 'Failed to initialize contract'
      return false
    }
  }

  // Reinitialize contract when signer changes
  const reinitializeContract = () => {
    if (contractAddress && contractABI) {
      initializeContract()
    }
  }

  // Watch for provider/signer changes
  if (watchProvider) {
    watch([provider, signer], () => {
      reinitializeContract()
    }, { immediate: false })
  }

  // Auto-connect if enabled
  if (autoConnect) {
    watch(isConnected, (connected) => {
      if (connected) {
        reinitializeContract()
      }
    }, { immediate: true })
  }

  // Generic contract method caller
  const callContractMethod = async (methodName, args = [], options = {}) => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    isLoading.value = true
    error.value = null
    transactionStatus.value = null

    try {
      const method = contract.value[methodName]
      if (!method) {
        throw new Error(`Method ${methodName} not found in contract`)
      }

      // Estimate gas if it's a write operation (ethers v6 syntax)
      if (hasSigner.value && methodName !== 'callStatic') {
        try {
          const estimator = contract.value.estimateGas?.[methodName]
          if (typeof estimator === 'function') {
            const gasEstimateValue = await estimator(...args)
            gasEstimate.value = gasEstimateValue.toString()
          }
        } catch (gasError) {
          console.warn('Gas estimation failed:', gasError)
        }
      }

      // Call the method
      const result = await method(...args, options)
      
      // Handle transaction response
      if (result && typeof result.wait === 'function') {
        transactionStatus.value = 'pending'
        const receipt = await result.wait()
        transactionStatus.value = 'confirmed'
        return { result, receipt }
      }

      return { result }
    } catch (err) {
      console.error(`Error calling ${methodName}:`, err)
      error.value = err.message || `Failed to call ${methodName}`
      transactionStatus.value = 'failed'
      throw err
    } finally {
      isLoading.value = false
    }
  }

  // Read-only contract method
  const read = async (methodName, args = []) => {
    return await callContractMethod(methodName, args)
  }

  // Write contract method (requires signer)
  const write = async (methodName, args = [], options = {}) => {
    if (!hasSigner.value) {
      throw new Error('Signer required for write operations')
    }
    return await callContractMethod(methodName, args, options)
  }

  // Get contract events
  const getEvents = async (eventName, filter = {}, fromBlock = 0, toBlock = 'latest') => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const filterObj = contract.value.filters[eventName](...Object.values(filter))
      const events = await contract.value.queryFilter(filterObj, fromBlock, toBlock)
      return events
    } catch (err) {
      console.error(`Error getting events for ${eventName}:`, err)
      error.value = `Failed to get events for ${eventName}`
      throw err
    }
  }

  // Listen to contract events
  const listenToEvent = (eventName, callback, filter = {}) => {
    if (!isContractReady.value) {
      throw new Error('Contract is not ready')
    }

    try {
      const filterObj = contract.value.filters[eventName](...Object.values(filter))
      contract.value.on(filterObj, callback)
      
      // Return cleanup function
      return () => {
        contract.value.off(filterObj, callback)
      }
    } catch (err) {
      console.error(`Error listening to ${eventName}:`, err)
      error.value = `Failed to listen to ${eventName}`
      throw err
    }
  }

  // Get contract info
  const getContractInfo = () => {
    if (!contract.value) return null

    return {
      address: contract.value.target,
      abi: contractABI,
      provider: provider.value,
      signer: signer.value,
      isConnected: isConnected.value
    }
  }

  // Utility method to format contract address
  const formatAddress = (address) => {
    if (!address) return ''
    return `${address.slice(0, 6)}...${address.slice(-4)}`
  }

  // Utility method to format token amounts
  const formatTokenAmount = (amount, decimals = 18) => {
    if (!amount) return '0'
    
    // Ensure decimals is a valid number
    const safeDecimals = isNaN(decimals) ? 18 : Number(decimals)
    
    // Handle different response formats from contract calls
    let actualAmount = amount
    if (typeof amount === 'object' && amount !== null) {
      // If it's an object with a result property, extract the result
      if (amount.result !== undefined) {
        actualAmount = amount.result
      } else if (amount.value !== undefined) {
        actualAmount = amount.value
      } else if (amount.toString) {
        // If it has a toString method, use it
        actualAmount = amount.toString()
      } else {
        console.warn('Unexpected amount format:', amount)
        return '0'
      }
    }
    
    // Convert to string if it's not already
    const amountStr = actualAmount.toString()
    
    // Handle zero or empty values
    if (!amountStr || amountStr === '0' || amountStr === '0x0') {
      return '0'
    }
    
    // Check if the amount is already a formatted decimal string (contains a dot)
    if (amountStr.includes('.')) {
      // Already formatted, just return with proper decimal places
      return parseFloat(amountStr).toFixed(4)
    }
    
    try {
      const formattedAmount = ethers.formatUnits(amountStr, safeDecimals)
      // Format to 4 decimal places to prevent overlapping
      return parseFloat(formattedAmount).toFixed(4)
    } catch (err) {
      console.error('Error formatting token amount:', err, 'Amount:', amountStr, 'Decimals:', safeDecimals)
      return '0'
    }
  }

  // Utility method to parse token amounts
  const parseTokenAmount = (amount, decimals = 18) => {
    if (!amount) return '0'
    return ethers.parseUnits(amount.toString(), decimals)
  }

  return {
    // State
    contract,
    isLoading,
    error,
    transactionStatus,
    gasEstimate,

    // Computed
    isContractReady,
    hasSigner,

    // Wallet
    account,

    // Methods
    initializeContract,
    callContractMethod,
    read,
    write,
    getEvents,
    listenToEvent,
    getContractInfo,
    formatAddress,
    formatTokenAmount,
    parseTokenAmount
  }
}

// Factory function for creating contract instances
export function createContract(contractAddress, contractABI, options = {}) {
  return useContract(contractAddress, contractABI, options)
}

// Utility function to load contract ABI from JSON file
export async function loadContractABI(abiPath) {
  try {
    const response = await fetch(abiPath)
    const abi = await response.json()
    return abi
  } catch (err) {
    console.error('Error loading contract ABI:', err)
    throw new Error('Failed to load contract ABI')
  }
}
