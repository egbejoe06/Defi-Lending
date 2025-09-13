<template>
  <nav class="bg-black border-b border-white">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
      <div class="flex justify-between h-16">
        <div class="flex items-center space-x-8">
          <h1 class="text-2xl font-bold text-white">DeFi Lending</h1>
          <!-- Desktop Navigation Links -->
          <div class="hidden md:flex space-x-6">
            <router-link 
              to="/" 
              class="text-white hover:text-gray-300 transition-colors"
              :class="{ 'text-gray-300': $route.name === 'home' }"
            >
              Home
            </router-link>
            <router-link 
              to="/lending" 
              class="text-white hover:text-gray-300 transition-colors"
              :class="{ 'text-gray-300': $route.name === 'lending' }"
            >
              Lending
            </router-link>
            <router-link 
              to="/faucet" 
              class="text-white hover:text-gray-300 transition-colors"
              :class="{ 'text-gray-300': $route.name === 'faucet' }"
            >
              Faucet
            </router-link>
          </div>
        </div>
        
        <!-- Mobile menu button -->
        <div class="md:hidden flex items-center">
          <button
            @click="toggleMobileMenu"
            class="text-white hover:text-gray-300 focus:outline-none focus:text-gray-300"
            aria-label="Toggle mobile menu"
          >
            <svg class="h-6 w-6" fill="none" viewBox="0 0 24 24" stroke="currentColor">
              <path v-if="!isMobileMenuOpen" stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M4 6h16M4 12h16M4 18h16" />
              <path v-else stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12" />
            </svg>
          </button>
        </div>
        
        <div class="hidden md:flex items-center space-x-4">
          <!-- Wallet Connection Status -->
          <div v-if="isConnected" class="flex items-center space-x-3">
            <div class="text-sm">
              <div class="text-green-400">{{ formattedAddress }}</div>
              <div class="text-xs text-gray-400">
                {{ balance ? `${formatBalance(balance)} ETH` : 'Loading...' }}
              </div>
            </div>
            <button 
              @click="disconnectWallet"
              class="bg-red-600 text-white px-3 py-1 text-sm border border-red-600 hover:bg-red-700 transition-colors"
            >
              Disconnect
            </button>
          </div>
          <button 
            v-else
            @click="connectWallet"
            :disabled="isConnecting"
            class="bg-white text-black px-4 py-2 border border-white hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {{ isConnecting ? 'Connecting...' : 'Connect Wallet' }}
          </button>
          
          <!-- Error Display -->
          <div v-if="error" class="text-red-400 text-sm max-w-xs">
            {{ error }}
          </div>
        </div>
      </div>
      
      <!-- Mobile menu overlay -->
      <div v-if="isMobileMenuOpen" class="md:hidden">
        <div class="px-2 pt-2 pb-3 space-y-1 bg-black border-t border-white">
          <router-link 
            to="/" 
            @click="closeMobileMenu"
            class="block px-3 py-2 text-white hover:text-gray-300 transition-colors"
            :class="{ 'text-gray-300': $route.name === 'home' }"
          >
            Home
          </router-link>
          <router-link 
            to="/lending" 
            @click="closeMobileMenu"
            class="block px-3 py-2 text-white hover:text-gray-300 transition-colors"
            :class="{ 'text-gray-300': $route.name === 'lending' }"
          >
            Lending
          </router-link>
          <router-link 
            to="/faucet" 
            @click="closeMobileMenu"
            class="block px-3 py-2 text-white hover:text-gray-300 transition-colors"
            :class="{ 'text-gray-300': $route.name === 'faucet' }"
          >
            Faucet
          </router-link>
          
          <!-- Mobile wallet section -->
          <div class="border-t border-gray-600 pt-3 mt-3">
            <div v-if="isConnected" class="px-3 py-2">
              <div class="text-sm text-green-400 mb-1">{{ formattedAddress }}</div>
              <div class="text-xs text-gray-400 mb-3">
                {{ balance ? `${formatBalance(balance)} ETH` : 'Loading...' }}
              </div>
              <button 
                @click="() => { disconnectWallet(); closeMobileMenu(); }"
                class="w-full bg-red-600 text-white px-3 py-2 text-sm border border-red-600 hover:bg-red-700 transition-colors"
              >
                Disconnect
              </button>
            </div>
            <div v-else class="px-3 py-2">
              <button 
                @click="() => { connectWallet(); closeMobileMenu(); }"
                :disabled="isConnecting"
                class="w-full bg-white text-black px-4 py-2 border border-white hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
              >
                {{ isConnecting ? 'Connecting...' : 'Connect Wallet' }}
              </button>
            </div>
            
            <!-- Error Display for mobile -->
            <div v-if="error" class="px-3 py-2 text-red-400 text-sm">
              {{ error }}
            </div>
          </div>
        </div>
      </div>
    </div>
  </nav>
</template>

<script setup>
import { ref } from 'vue'
import { useWallet } from '../composables/useWallet'

// Mobile menu state
const isMobileMenuOpen = ref(false)

// Mobile menu functions
const toggleMobileMenu = () => {
  isMobileMenuOpen.value = !isMobileMenuOpen.value
}

const closeMobileMenu = () => {
  isMobileMenuOpen.value = false
}

// Wallet functionality
const {
  isConnected,
  account,
  chainId,
  formattedAddress,
  isConnecting,
  error,
  balance,
  connectWallet,
  disconnectWallet,
  checkConnection
} = useWallet()

// Format balance for display
const formatBalance = (balanceWei) => {
  if (!balanceWei) return '0.00'
  // Convert from wei to ETH (divide by 10^18)
  const eth = Number(balanceWei) / Math.pow(10, 18)
  return eth.toFixed(4)
}
</script>
