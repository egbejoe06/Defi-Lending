<template>
  <div class="min-h-screen bg-black text-white font-mono">
    <!-- Navigation -->
    <Navbar />

    <!-- Hero Section -->
    <section class="bg-black text-white border-b border-white">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-20">
        <div class="text-center">
          <h1 class="text-4xl md:text-6xl font-bold mb-6">
            > MockUSD Faucet
          </h1>
          <p class="text-xl md:text-2xl mb-8 text-white">
            Get free MockUSD tokens for testing the lending protocol
          </p>
        </div>
      </div>
    </section>

    <!-- Faucet Interface -->
    <section class="py-16 bg-white text-black border-b border-black">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <!-- Connection Status -->
        <div v-if="!isConnected" class="text-center mb-12">
          <div class="bg-black text-white p-8 border border-black">
            <h2 class="text-2xl font-bold mb-4">> Connect Your Wallet</h2>
            <p class="mb-6">Connect your wallet to access the MockUSD faucet</p>
            <button 
              @click="connectWallet"
              :disabled="isConnecting"
              class="bg-white text-black px-8 py-3 border border-black font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {{ isConnecting ? 'Connecting...' : 'Connect Wallet' }}
            </button>
          </div>
        </div>

        <!-- Faucet Interface -->
        <div v-else class="space-y-8">
          <!-- Account Info -->
          <div class="bg-black text-white p-6 border border-black">
            <h2 class="text-2xl font-bold mb-4">> Account Information</h2>
            <div class="space-y-2">
              <p><span class="text-white">Address:</span> <span class="text-white font-mono">{{ account }}</span></p>
              <p><span class="text-white">MockUSD Balance:</span> <span class="text-white font-bold">{{ formattedBalance }}</span></p>
            </div>
          </div>

          <!-- Faucet Actions -->
          <div class="bg-white text-black p-6 border border-black">
            <h2 class="text-2xl font-bold mb-4">> Faucet Actions</h2>
            
            <!-- Get Tokens Button -->
            <div class="mb-6">
              <button 
                @click="requestTokens"
                :disabled="isLoading || !isContractReady"
                class="bg-black text-white px-8 py-3 border border-black font-semibold hover:bg-white hover:text-black transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {{ isLoading ? 'Processing...' : 'Get 10,000 MockUSD' }}
              </button>
              <p class="text-sm text-black mt-2">
                Click to receive 10,000 MockUSD tokens for testing
              </p>
            </div>

            <!-- Transaction Status -->
            <div v-if="transactionStatus" class="mt-6 p-4 border border-black">
              <h3 class="font-bold mb-2">> Transaction Status</h3>
              <p class="text-sm">
                <span class="font-semibold">Status:</span> {{ transactionStatus.status }}
              </p>
              <p v-if="transactionStatus.hash" class="text-sm">
                <span class="font-semibold">Hash:</span> 
                <a 
                  :href="`https://sepolia.etherscan.io/tx/${transactionStatus.hash}`"
                  target="_blank"
                  class="text-black underline hover:no-underline"
                >
                  {{ transactionStatus.hash }}
                </a>
              </p>
            </div>

            <!-- Error Display -->
            <div v-if="error" class="mt-6 p-4 border border-red-500 bg-red-50">
              <h3 class="font-bold text-red-700 mb-2">> Error</h3>
              <p class="text-red-700 text-sm">{{ error }}</p>
              <p v-if="error.includes('already has tokens')" class="text-red-700 text-sm mt-2">
                <strong>Note:</strong> You already have MockUSD tokens. The faucet only works once per address. 
                Your current balance is shown above.
              </p>
            </div>
          </div>

          <!-- Refresh Button -->
          <div class="text-center">
            <button 
              @click="refreshAll"
              :disabled="isLoading"
              class="border border-black text-black px-6 py-2 font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {{ isLoading ? 'Refreshing...' : 'Refresh Balance' }}
            </button>
          </div>
        </div>
      </div>
    </section>

    <!-- Information Section -->
    <section class="py-16 bg-black text-white border-b border-white">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <h2 class="text-3xl font-bold mb-8 text-center">> About the Faucet</h2>
        
        <div class="grid md:grid-cols-2 gap-8">
          <div class="border border-white p-6">
            <h3 class="text-xl font-semibold mb-4">> How It Works</h3>
            <ul class="space-y-2 text-white">
              <li>• Connect your wallet to the Sepolia testnet</li>
              <li>• Click "Get 100 MockUSD" to request tokens</li>
              <li>• Tokens are sent directly to your connected wallet</li>
              <li>• Use tokens to test the lending protocol</li>
            </ul>
          </div>

          <div class="border border-white p-6">
            <h3 class="text-xl font-semibold mb-4">> Important Notes</h3>
            <ul class="space-y-2 text-white">
              <li>• Tokens are for testing purposes only</li>
              <li>• No real value or monetary worth</li>
              <li>• Use Sepolia ETH for gas fees</li>
              <li>• Refresh balance after transactions</li>
            </ul>
          </div>
        </div>
      </div>
    </section>

    <!-- Footer -->
    <footer class="bg-white text-black py-8 border-t border-black">
      <div class="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center">
          <h3 class="text-xl font-bold mb-2">> MockUSD Faucet</h3>
          <p class="text-black">Built with Foundry • Powered by Ethereum</p>
        </div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import Navbar from '../components/Navbar.vue'
import { useWallet } from '../composables/useWallet'
import { useMockUSD } from '../composables/useMockUSD'
import { CONTRACT_ADDRESSES } from '../config/contract.js'

// MockUSD contract address from config
const MOCKUSD_CONTRACT_ADDRESS = CONTRACT_ADDRESSES.MockUSD

// Wallet functionality
const { isConnected, connectWallet, isConnecting, account } = useWallet()

// MockUSD functionality (includes faucet)
const {
  balance,
  formattedBalance,
  isLoading,
  error,
  transactionStatus,
  isContractReady,
  faucet,
  refreshAll
} = useMockUSD(MOCKUSD_CONTRACT_ADDRESS)

// Faucet-specific state
const lastFaucetTime = ref(null)
const faucetCooldown = 60000 // 1 minute cooldown

// Faucet method
const requestTokens = async () => {
  try {
    const tx = await faucet()
    lastFaucetTime.value = Date.now()
    await refreshAll()
    return tx
  } catch (err) {
    console.error('Error requesting tokens from faucet:', err)
    throw err
  }
}

// Auto-refresh balance when component mounts
onMounted(async () => {
  if (isConnected.value && isContractReady.value) {
    await refreshAll()
  }
})
</script>
