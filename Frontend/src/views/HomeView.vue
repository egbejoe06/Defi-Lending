<template>
  <div class="min-h-screen bg-black text-white font-mono">
    <!-- Navigation -->
    <Navbar />

    <!-- Hero Section -->
    <section class="bg-black text-white border-b border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-20">
        <div class="text-center">
          <h1 class="text-4xl md:text-6xl font-bold mb-6">
            > Decentralized Lending Protocol
          </h1>
          <p class="text-xl md:text-2xl mb-8 text-white">
            Deposit ETH as collateral and borrow MockUSD tokens with competitive rates
          </p>
          <div class="flex flex-col sm:flex-row gap-4 justify-center">
            <router-link 
              v-if="isConnected"
              to="/lending"
              class="bg-white text-black px-8 py-3 border border-white font-semibold hover:bg-black hover:text-white transition-colors inline-block"
            >
              > Start Lending & Borrowing
            </router-link>
            <router-link 
              v-if="isConnected"
              to="/faucet"
              class="border border-white text-white px-8 py-3 font-semibold hover:bg-white hover:text-black transition-colors inline-block"
            >
              > Get MockUSD from Faucet
            </router-link>
            <button 
              v-else
              @click="connectWallet"
              :disabled="isConnecting"
              class="bg-white text-black px-8 py-3 border border-white font-semibold hover:bg-black hover:text-white transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
            >
              {{ isConnecting ? 'Connecting...' : 'Connect to Start Lending' }}
            </button>
            <button class="border border-white text-white px-8 py-3 font-semibold hover:bg-white hover:text-black transition-colors">
              > Learn More
            </button>
          </div>
        </div>
      </div>
    </section>

    <!-- Protocol Overview -->
    <section class="py-16 bg-black text-white border-b border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center mb-12">
          <h2 class="text-3xl md:text-4xl font-bold text-white mb-4">
            > How It Works
          </h2>
          <p class="text-lg text-white max-w-3xl mx-auto">
            Our lending protocol enables secure, decentralized borrowing against your ETH collateral with transparent interest rates and automated liquidation protection.
          </p>
        </div>

        <div class="grid md:grid-cols-3 gap-8">
          <!-- Step 1 -->
          <div class="text-center border border-white p-6">
            <div class="w-16 h-16 border border-white flex items-center justify-center mx-auto mb-4">
              <span class="text-2xl font-bold text-white">1</span>
            </div>
            <h3 class="text-xl font-semibold text-white mb-2">> Deposit Collateral</h3>
            <p class="text-white">Deposit ETH as collateral to increase your borrowing capacity with a 50% LTV ratio.</p>
          </div>

          <!-- Step 2 -->
          <div class="text-center border border-white p-6">
            <div class="w-16 h-16 border border-white flex items-center justify-center mx-auto mb-4">
              <span class="text-2xl font-bold text-white">2</span>
            </div>
            <h3 class="text-xl font-semibold text-white mb-2">> Borrow MockUSD</h3>
            <p class="text-white">Borrow MockUSD tokens against your ETH collateral with competitive 10% APR.</p>
          </div>

          <!-- Step 3 -->
          <div class="text-center border border-white p-6">
            <div class="w-16 h-16 border border-white flex items-center justify-center mx-auto mb-4">
              <span class="text-2xl font-bold text-white">3</span>
            </div>
            <h3 class="text-xl font-semibold text-white mb-2">> Manage Position</h3>
            <p class="text-white">Monitor your position, repay debt, or withdraw collateral when safe.</p>
          </div>
        </div>
      </div>
    </section>

    <!-- Features Section -->
    <section class="py-16 bg-white text-black border-b border-black">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center mb-12">
          <h2 class="text-3xl md:text-4xl font-bold text-black mb-4">
            > Key Features
          </h2>
        </div>

        <div class="grid md:grid-cols-2 lg:grid-cols-3 gap-8">
          <!-- Collateralized Lending -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <ShieldCheckIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> Collateralized Lending</h3>
            <p class="text-black">ETH serves as collateral for MockUSD loans with configurable LTV ratios and real-time monitoring.</p>
          </div>

          <!-- Interest System -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <CurrencyDollarIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> Interest System</h3>
            <p class="text-black">Time-based interest accrual with 10% APR and compound interest on existing debt.</p>
          </div>

          <!-- Liquidation Mechanism -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <ExclamationTriangleIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> Liquidation Protection</h3>
            <p class="text-black">Automatic liquidation when collateral ratio falls below 110% threshold with partial liquidation support.</p>
          </div>

          <!-- User-Friendly -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <UserIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> User-Friendly</h3>
            <p class="text-black">MockUSD faucet for testing, comprehensive account data queries, and emergency pause functionality.</p>
          </div>

          <!-- Security -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <LockClosedIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> Security Features</h3>
            <p class="text-black">ReentrancyGuard protection, pausable contracts, access control, and comprehensive input validation.</p>
          </div>

          <!-- Decentralized -->
          <div class="bg-white p-6 border border-black">
            <div class="w-12 h-12 border border-black flex items-center justify-center mb-4">
              <GlobeAltIcon class="w-6 h-6 text-black" />
            </div>
            <h3 class="text-xl font-semibold text-black mb-2">> Decentralized</h3>
            <p class="text-black">Built on Ethereum with smart contracts, no intermediaries, and transparent operations.</p>
          </div>
        </div>
      </div>
    </section>

    <!-- Protocol Parameters -->
    <section class="py-16 bg-black text-white border-b border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center mb-12">
          <h2 class="text-3xl md:text-4xl font-bold text-white mb-4">
            > Protocol Parameters
          </h2>
        </div>

        <div class="grid md:grid-cols-2 lg:grid-cols-4 gap-6">
          <div class="bg-black p-6 border border-white text-center">
            <div class="text-3xl font-bold text-white mb-2">10%</div>
            <div class="text-white">Annual Interest Rate</div>
          </div>
          <div class="bg-black p-6 border border-white text-center">
            <div class="text-3xl font-bold text-white mb-2">50%</div>
            <div class="text-white">Maximum LTV Ratio</div>
          </div>
          <div class="bg-black p-6 border border-white text-center">
            <div class="text-3xl font-bold text-white mb-2">110%</div>
            <div class="text-white">Liquidation Threshold</div>
          </div>
          <div class="bg-black p-6 border border-white text-center">
            <div class="text-3xl font-bold text-white mb-2">6</div>
            <div class="text-white">MockUSD Decimals</div>
          </div>
        </div>
      </div>
    </section>

    <!-- CTA Section -->
    <section class="py-16 bg-white text-black border-b border-black">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 text-center">
        <h2 class="text-3xl md:text-4xl font-bold mb-4">
          > Ready to Start Lending?
        </h2>
        <p class="text-xl mb-8 text-black">
          Join the decentralized lending revolution and start earning with your ETH collateral.
        </p>
        <div class="flex flex-col sm:flex-row gap-4 justify-center">
          <router-link 
            v-if="isConnected"
            to="/lending"
            class="bg-black text-white px-8 py-3 border border-black font-semibold hover:bg-white hover:text-black transition-colors inline-block"
          >
            > Start Lending & Borrowing
          </router-link>
          <router-link 
            v-if="isConnected"
            to="/faucet"
            class="border border-black text-black px-8 py-3 font-semibold hover:bg-black hover:text-white transition-colors inline-block"
          >
            > Get MockUSD from Faucet
          </router-link>
          <button 
            v-else
            @click="connectWallet"
            :disabled="isConnecting"
            class="bg-black text-white px-8 py-3 border border-black font-semibold hover:bg-white hover:text-black transition-colors disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {{ isConnecting ? 'Connecting...' : 'Connect to Start Lending' }}
          </button>
          <button class="border border-black text-black px-8 py-3 font-semibold hover:bg-black hover:text-white transition-colors">
            > View Documentation
          </button>
        </div>
      </div>
    </section>

    <!-- Footer -->
    <footer class="bg-black text-white py-8 border-t border-white">
      <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
        <div class="text-center">
          <h3 class="text-xl font-bold mb-2">> DeFi Lending Protocol</h3>
          <p class="text-white">Built with Foundry • Powered by Ethereum</p>
        </div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { 
  ShieldCheckIcon, 
  CurrencyDollarIcon, 
  ExclamationTriangleIcon, 
  UserIcon, 
  LockClosedIcon, 
  GlobeAltIcon 
} from '@heroicons/vue/24/outline'
import Navbar from '../components/Navbar.vue'
import { useWallet } from '../composables/useWallet'

// Wallet functionality for the main content
const { isConnected, connectWallet, isConnecting } = useWallet()
</script>
