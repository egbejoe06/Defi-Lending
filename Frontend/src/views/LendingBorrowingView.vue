<template>
  <div class="min-h-screen bg-black text-white font-mono">
    <!-- Navigation -->
    <Navbar />

    <!-- Hero Section -->
    <section class="bg-black text-white border-b border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20">
        <div class="text-center">
          <h1 class="text-4xl md:text-6xl font-bold mb-6">
            > Lending & Borrowing
          </h1>
          <p class="text-xl md:text-2xl mb-8 text-white">
            Deposit ETH as collateral and borrow MockUSD with competitive rates
          </p>
        </div>
      </div>
    </section>

    <!-- Connection Status -->
    <div v-if="!isConnected" class="py-16 bg-white text-black border-b border-black">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
        <div class="bg-black text-white p-8 border border-black">
          <h2 class="text-2xl font-bold mb-4">> Connect Your Wallet</h2>
          <p class="mb-6">Connect your wallet to access the lending protocol</p>
          <button 
            @click="connectWallet"
            :disabled="isConnecting"
            class="bg-white text-black px-8 py-3 border border-black font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {{ isConnecting ? 'Connecting...' : 'Connect Wallet' }}
          </button>
        </div>
      </div>
    </div>

    <!-- Main Interface -->
    <div v-else class="py-16 bg-white text-black border-b border-black">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <!-- Loading State -->
        <div v-if="isLoading && !isContractReady" class="text-center py-12">
          <div class="bg-black text-white p-8 border border-black">
            <h2 class="text-2xl font-bold mb-4">> Loading Protocol Data</h2>
            <p>Please wait while we load your account data and price information...</p>
          </div>
        </div>

        <!-- Error State -->
        <div v-else-if="error" class="mb-8 p-6 border border-red-500 bg-red-50">
          <h3 class="font-bold text-red-700 mb-2">> Error</h3>
          <p class="text-red-700">{{ error }}</p>
          <button 
            @click="refreshAll"
            class="mt-4 bg-red-700 text-white px-4 py-2 border border-red-700 font-semibold hover:bg-white hover:text-red-700 transition-colors"
          >
            Retry
          </button>
        </div>

        <!-- Main Content -->
        <div v-else class="space-y-8">
          <!-- Account Overview -->
          <div class="bg-black text-white p-6 border border-black">
            <h2 class="text-2xl font-bold mb-6">> Account Overview</h2>
            
            <div class="grid md:grid-cols-2 lg:grid-cols-4 gap-6">
              <!-- ETH Balance -->
              <div class="border border-white p-4">
                <h3 class="text-lg font-semibold mb-2">ETH Balance</h3>
                <p class="text-2xl font-bold">{{ ethBalance }}</p>
                <p class="text-sm text-white">Available for collateral</p>
              </div>

              <!-- Collateral Deposited -->
              <div class="border border-white p-4">
                <h3 class="text-lg font-semibold mb-2">Collateral Deposited</h3>
                <p class="text-2xl font-bold">{{ collateralBalance }} ETH</p>
                <p class="text-sm text-white">Value: ${{ collateralValueUSD }}</p>
              </div>

              <!-- Debt Balance -->
              <div class="border border-white p-4">
                <h3 class="text-lg font-semibold mb-2">Debt Balance</h3>
                <p class="text-2xl font-bold">{{ debtBalance }} MockUSD</p>
                <p class="text-sm text-white">Outstanding debt</p>
              </div>

              <!-- Position Health -->
              <div class="border border-white p-4">
                <h3 class="text-lg font-semibold mb-2">Position Health</h3>
                <p class="text-2xl font-bold" :class="isPositionSafe ? 'text-green-400' : 'text-red-400'">
                  {{ isPositionSafe ? 'SAFE' : 'AT RISK' }}
                </p>
                <p class="text-sm text-white">
                  {{ isPositionSafe ? 'Above liquidation threshold' : 'Near liquidation threshold' }}
                </p>
              </div>
            </div>
          </div>

          <!-- Protocol Parameters -->
          <div class="bg-white text-black p-6 border border-black">
            <h2 class="text-2xl font-bold mb-6">> Protocol Parameters</h2>
            
            <div class="grid md:grid-cols-2 lg:grid-cols-4 gap-6">
              <div class="border border-black p-4">
                <h3 class="text-lg font-semibold mb-2">ETH Price</h3>
                <p class="text-2xl font-bold">${{ ethPrice }}</p>
              </div>
              
              <div class="border border-black p-4">
                <h3 class="text-lg font-semibold mb-2">Interest Rate</h3>
                <p class="text-2xl font-bold">{{ interestRate }}% APR</p>
              </div>
              
              <div class="border border-black p-4">
                <h3 class="text-lg font-semibold mb-2">Max LTV</h3>
                <p class="text-2xl font-bold">{{ ltv }}%</p>
              </div>
              
              <div class="border border-black p-4">
                <h3 class="text-lg font-semibold mb-2">Liquidation Threshold</h3>
                <p class="text-2xl font-bold">{{ liquidationThreshold }}%</p>
              </div>
            </div>
          </div>

          <!-- Action Panels -->
          <div class="grid lg:grid-cols-2 gap-8">
            <!-- Collateral Management -->
            <div class="bg-black text-white p-6 border border-black">
              <h2 class="text-2xl font-bold mb-6">> Collateral Management</h2>
              
              <!-- Deposit Collateral -->
              <div class="mb-8">
                <h3 class="text-lg font-semibold mb-4">Deposit ETH as Collateral</h3>
                <div class="space-y-4">
                  <div>
                    <label class="block text-sm font-medium mb-2">Amount (ETH)</label>
                    <input
                      v-model="depositAmount"
                      type="number"
                      step="0.001"
                      min="0"
                      placeholder="0.0"
                      class="w-full px-3 py-2 bg-white text-black border border-white focus:outline-none focus:ring-2 focus:ring-white"
                    />
                  </div>
                  
                  <div class="text-sm text-white">
                    <p>Max borrowable: {{ maxBorrowAmount }} MockUSD</p>
                    <p>Collateral value: ${{ (parseFloat(depositAmount || 0) * parseFloat(ethPrice)).toFixed(2) }}</p>
                  </div>
                  
                  <button
                    @click="handleDepositCollateral"
                    :disabled="!depositAmount || isLoading || parseFloat(depositAmount) <= 0 || parseFloat(depositAmount) > parseFloat(ethBalance)"
                    class="w-full bg-white text-black px-6 py-3 border border-white font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
                  >
                    {{ isLoading ? 'Processing...' : 'Deposit Collateral' }}
                  </button>
                  
                  <div v-if="depositAmount && parseFloat(depositAmount) > parseFloat(ethBalance)" class="text-sm text-red-400 mt-2">
                    Insufficient ETH balance. You have {{ ethBalance }} ETH available.
                  </div>
                </div>
              </div>

              <!-- Withdraw Collateral -->
              <div>
                <h3 class="text-lg font-semibold mb-4">Withdraw ETH Collateral</h3>
                <div class="space-y-4">
                  <div>
                    <label class="block text-sm font-medium mb-2">Amount (ETH)</label>
                    <input
                      v-model="withdrawAmount"
                      type="number"
                      step="0.001"
                      min="0"
                      :max="collateralBalance"
                      placeholder="0.0"
                      class="w-full px-3 py-2 bg-white text-black border border-white focus:outline-none focus:ring-2 focus:ring-white"
                    />
                  </div>
                  
                  <div class="text-sm text-white">
                    <p>Available: {{ collateralBalance }} ETH</p>
                    <p>Remaining collateral value: ${{ ((parseFloat(collateralBalance) - parseFloat(withdrawAmount || 0)) * parseFloat(ethPrice)).toFixed(2) }}</p>
                  </div>
                  
                  <button
                    @click="handleWithdrawCollateral"
                    :disabled="!withdrawAmount || isLoading || parseFloat(withdrawAmount) <= 0 || parseFloat(withdrawAmount) > parseFloat(collateralBalance)"
                    class="w-full bg-white text-black px-6 py-3 border border-white font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
                  >
                    {{ isLoading ? 'Processing...' : 'Withdraw Collateral' }}
                  </button>
                </div>
              </div>
            </div>

            <!-- Borrowing Management -->
            <div class="bg-white text-black p-6 border border-black">
              <h2 class="text-2xl font-bold mb-6">> Borrowing Management</h2>
              
              <!-- Borrow MockUSD -->
              <div class="mb-8">
                <h3 class="text-lg font-semibold mb-4">Borrow MockUSD</h3>
                <div class="space-y-4">
                  <div>
                    <label class="block text-sm font-medium mb-2">Amount (MockUSD)</label>
                    <input
                      v-model="borrowAmount"
                      type="number"
                      step="0.01"
                      min="0"
                      :max="maxBorrowAmount"
                      placeholder="0.0"
                      class="w-full px-3 py-2 bg-black text-white border border-black focus:outline-none focus:ring-2 focus:ring-black"
                    />
                  </div>
                  
                  <div class="text-sm text-black">
                    <p>Max borrowable: {{ maxBorrowAmount }} MockUSD</p>
                    <p>Required collateral: {{ calculateCollateralNeeded(borrowAmount) }} ETH</p>
                    <p>Interest rate: {{ interestRate }}% APR</p>
                  </div>
                  
                  <button
                    @click="handleBorrow"
                    :disabled="!borrowAmount || isLoading || parseFloat(borrowAmount) <= 0 || parseFloat(borrowAmount) > parseFloat(maxBorrowAmount)"
                    class="w-full bg-black text-white px-6 py-3 border border-black font-semibold hover:bg-white hover:text-black transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
                  >
                    {{ isLoading ? 'Processing...' : 'Borrow MockUSD' }}
                  </button>
                </div>
              </div>

              <!-- Repay Debt -->
              <div>
                <h3 class="text-lg font-semibold mb-4">Repay MockUSD Debt</h3>
                <div class="space-y-4">
                  <div>
                    <label class="block text-sm font-medium mb-2">Amount (MockUSD)</label>
                    <input
                      v-model="repayAmount"
                      type="number"
                      step="0.01"
                      min="0"
                      :max="debtBalance"
                      placeholder="0.0"
                      class="w-full px-3 py-2 bg-black text-white border border-black focus:outline-none focus:ring-2 focus:ring-black"
                    />
                  </div>
                  
                  <div class="text-sm text-black">
                    <p>Current debt: {{ debtBalance }} MockUSD</p>
                    <p>Available balance: {{ formattedMockUSDBalance }} MockUSD</p>
                    <p class="text-blue-600 font-medium">
                      ℹ️ Repay requires two transactions: approval + repay
                    </p>
                    <p v-if="parseFloat(repayAmount) > parseFloat(formattedMockUSDBalance)" class="text-red-600 font-semibold">
                      ⚠️ Insufficient MockUSD balance. Get more tokens from the <router-link to="/faucet" class="underline">faucet</router-link>.
                    </p>
                  </div>
                  
                  <button
                    @click="handleRepay"
                    :disabled="!repayAmount || isLoading || parseFloat(repayAmount) <= 0 || parseFloat(repayAmount) > parseFloat(debtBalance) || parseFloat(repayAmount) > parseFloat(formattedMockUSDBalance)"
                    class="w-full bg-black text-white px-6 py-3 border border-black font-semibold hover:bg-white hover:text-black transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
                  >
                    {{ isLoading ? 'Processing...' : 'Approve & Repay Debt' }}
                  </button>
                </div>
              </div>
            </div>
          </div>

          <!-- Transaction Status -->
          <div v-if="transactionStatus" class="bg-black text-white p-6 border border-black">
            <h2 class="text-2xl font-bold mb-4">> Transaction Status</h2>
            <div class="space-y-2">
              <p><span class="font-semibold">Status:</span> {{ transactionStatus }}</p>
              <p v-if="gasEstimate" class="text-sm text-white">
                <span class="font-semibold">Gas Estimate:</span> {{ gasEstimate }}
              </p>
            </div>
          </div>

          <!-- Refresh Button -->
          <div class="text-center">
            <button 
              @click="handleRefresh"
              :disabled="isLoading"
              class="border border-black text-black px-6 py-2 font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {{ isLoading ? 'Refreshing...' : 'Refresh Data' }}
            </button>
          </div>
        </div>
      </div>
    </div>

    <!-- Information Section -->
    <section class="py-16 bg-black text-white border-b border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <h2 class="text-3xl font-bold mb-8 text-center">> How to Use the Protocol</h2>
        
        <div class="grid md:grid-cols-3 gap-8">
          <div class="border border-white p-6">
            <h3 class="text-xl font-semibold mb-4">> 1. Deposit Collateral</h3>
            <ul class="space-y-2 text-white">
              <li>• Deposit ETH as collateral</li>
              <li>• Maintain 50% LTV ratio</li>
              <li>• Earn borrowing capacity</li>
              <li>• Monitor position health</li>
            </ul>
          </div>

          <div class="border border-white p-6">
            <h3 class="text-xl font-semibold mb-4">> 2. Borrow MockUSD</h3>
            <ul class="space-y-2 text-white">
              <li>• Borrow against your collateral</li>
              <li>• Pay 10% APR interest</li>
              <li>• Use borrowed funds freely</li>
              <li>• Repay anytime</li>
            </ul>
          </div>

          <div class="border border-white p-6">
            <h3 class="text-xl font-semibold mb-4">> 3. Manage Position</h3>
            <ul class="space-y-2 text-white">
              <li>• Monitor collateral ratio</li>
              <li>• Add more collateral if needed</li>
              <li>• Repay debt to reduce risk</li>
              <li>• Withdraw excess collateral</li>
            </ul>
          </div>
        </div>
      </div>
    </section>

    <!-- Footer -->
    <footer class="bg-white text-black py-8 border-t border-black">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center">
          <h3 class="text-xl font-bold mb-2">> DeFi Lending Protocol</h3>
          <p class="text-black">Built with Foundry • Powered by Ethereum</p>
        </div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { ref, computed, onMounted, watch } from 'vue'
import Navbar from '../components/Navbar.vue'
import { useWallet } from '../composables/useWallet'
import { useLending } from '../composables/useLending'
import { useMockUSD } from '../composables/useMockUSD'
import { CONTRACT_ADDRESSES } from '../config/contract.js'

// Contract addresses
const LENDING_CONTRACT_ADDRESS = CONTRACT_ADDRESSES.Lending
const MOCKUSD_CONTRACT_ADDRESS = CONTRACT_ADDRESSES.MockUSD

// Wallet functionality
const { isConnected, connectWallet, isConnecting, account } = useWallet()

// Lending functionality
const {
  // State
  isLoading,
  error,
  transactionStatus,
  gasEstimate,
  isContractReady,
  hasSigner,
  
  // Lending-specific state
  collateralBalance,
  debtBalance,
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
  refreshAccountData,
  refreshContractData,
  refreshAll,
  calculateCollateralNeeded
} = useLending(LENDING_CONTRACT_ADDRESS)

// MockUSD functionality for balance checking
const {
  balance: mockUSDBalance,
  formattedBalance: formattedMockUSDBalance,
  refreshAll: refreshMockUSDBalance
} = useMockUSD(MOCKUSD_CONTRACT_ADDRESS)

// Form inputs
const depositAmount = ref('')
const withdrawAmount = ref('')
const borrowAmount = ref('')
const repayAmount = ref('')

// ETH balance (simplified - in real app, you'd get this from wallet)
const ethBalance = ref('0.0')

// Get real ETH balance from wallet
const updateETHBalance = async () => {
  try {
    if (isConnected.value && account.value) {
      // Get ETH balance from wallet
      const balance = await window.ethereum.request({
        method: 'eth_getBalance',
        params: [account.value, 'latest']
      })
      // Convert from wei to ETH
      const ethBalanceWei = parseInt(balance, 16)
      const ethBalanceFormatted = (ethBalanceWei / Math.pow(10, 18)).toFixed(6)
      ethBalance.value = ethBalanceFormatted
      console.log('Real ETH balance:', ethBalance.value)
    } else {
      // Fallback to mock balance for demo
      ethBalance.value = '1.5'
    }
  } catch (err) {
    console.error('Error getting ETH balance:', err)
    // Fallback to mock balance
    ethBalance.value = '1.5'
  }
}

// Transaction handlers
const handleDepositCollateral = async () => {
  try {
    console.log('Attempting to deposit:', depositAmount.value, 'ETH')
    console.log('Parsed amount:', parseTokenAmount(depositAmount.value, 18))
    console.log('Current ETH balance:', ethBalance.value)
    
    await depositCollateral(depositAmount.value)
    depositAmount.value = ''
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
    console.log('Deposit successful!')
  } catch (err) {
    console.error('Error depositing collateral:', err)
    // Show user-friendly error message
    alert(`Deposit failed: ${err.message}`)
  }
}

const handleWithdrawCollateral = async () => {
  try {
    await withdrawCollateral(withdrawAmount.value)
    withdrawAmount.value = ''
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
  } catch (err) {
    console.error('Error withdrawing collateral:', err)
  }
}

const handleBorrow = async () => {
  try {
    await borrow(borrowAmount.value)
    borrowAmount.value = ''
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
  } catch (err) {
    console.error('Error borrowing:', err)
  }
}

const handleRepay = async () => {
  try {
    // Validate MockUSD balance before attempting repay
    const repayAmountNum = parseFloat(repayAmount.value)
    const mockUSDBalanceNum = parseFloat(formattedMockUSDBalance.value)
    
    if (repayAmountNum > mockUSDBalanceNum) {
      throw new Error(`Insufficient MockUSD balance. You have ${formattedMockUSDBalance.value} MockUSD but trying to repay ${repayAmount.value} MockUSD. Please get more MockUSD from the faucet first.`)
    }
    
    console.log('Starting repay process...')
    console.log('This will first approve the lending contract to burn your MockUSD tokens, then proceed with the repay.')
    
    await repay(repayAmount.value)
    repayAmount.value = ''
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
    console.log('Repay completed successfully!')
  } catch (err) {
    console.error('Error repaying:', err)
    
    // Show user-friendly error messages
    if (err.message.includes('Insufficient MockUSD balance')) {
      alert(err.message)
    } else if (err.message.includes('InsufficientBalance')) {
      alert('Insufficient MockUSD balance. Please get more MockUSD from the faucet first.')
    } else if (err.message.includes('execution reverted')) {
      alert('Transaction failed. Please check your MockUSD balance and try again.')
    } else if (err.message.includes('User rejected')) {
      alert('Transaction was cancelled. Please try again if you want to repay your debt.')
    } else {
      alert(`Repay failed: ${err.message}`)
    }
  }
}

// Refresh handler
const handleRefresh = async () => {
  try {
    await updateETHBalance() // Update ETH balance
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
  } catch (err) {
    console.error('Error refreshing data:', err)
  }
}

// Auto-refresh when component mounts
onMounted(async () => {
  await updateETHBalance() // Get real ETH balance
  if (isConnected.value && isContractReady.value) {
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
  }
})

// Watch for connection changes
watch(isConnected, async (connected) => {
  if (connected && isContractReady.value) {
    await updateETHBalance() // Update ETH balance when connected
    await Promise.all([refreshAll(), refreshMockUSDBalance()])
  }
})
</script>
