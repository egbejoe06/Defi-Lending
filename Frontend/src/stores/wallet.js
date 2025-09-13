import { defineStore } from "pinia";
import { ref, computed, shallowRef, markRaw } from "vue";
import { BrowserProvider } from "ethers";

export const useWalletStore = defineStore("wallet", () => {
  // State
  const isConnected = ref(false);
  const account = ref(null);
  const chainId = ref(null);
  const provider = shallowRef(null);
  const signer = shallowRef(null);
  const isConnecting = ref(false);
  const error = ref(null);
  const balance = ref(null);

  // Getters
  const isSupportedChain = computed(() => {
    return chainId.value && [11155111, 80002].includes(chainId.value);
  });

  const formattedAddress = computed(() => {
    return account.value
      ? `${account.value.slice(0, 6)}...${account.value.slice(-4)}`
      : "";
  });

  // Actions
  const fetchBalance = async () => {
    if (!provider.value || !account.value) {
      balance.value = null;
      return;
    }

    try {
      // Ensure provider is properly initialized and has the getBalance method
      if (typeof provider.value.getBalance !== "function") {
        console.error(
          "Provider does not have getBalance method:",
          provider.value
        );
        balance.value = null;
        return;
      }

      const balanceWei = await provider.value.getBalance(account.value);
      balance.value = balanceWei;
    } catch (err) {
      console.error("Failed to fetch balance:", err);
      balance.value = null;
    }
  };

  const refreshBalance = async () => {
    await fetchBalance();
  };

  const connectWallet = async () => {
    if (!window.ethereum) {
      error.value = "MetaMask not found. Please install MetaMask.";
      return false;
    }

    try {
      isConnecting.value = true;
      error.value = null;

      // Request account access
      const accounts = await window.ethereum.request({
        method: "eth_requestAccounts",
      });

      if (accounts.length === 0) {
        throw new Error("No accounts found");
      }

      const accountAddress = accounts[0];

      // Get current chain ID
      const chainIdHex = await window.ethereum.request({
        method: "eth_chainId",
      });
      const currentChainId = parseInt(chainIdHex, 16);

      // Setup provider and signer - Updated for v6
      const ethersProvider = new BrowserProvider(window.ethereum);
      const ethersSigner = await ethersProvider.getSigner();

      // Debug: Check if provider has required methods
      console.log("Provider created:", ethersProvider);
      console.log(
        "Provider methods:",
        Object.getOwnPropertyNames(Object.getPrototypeOf(ethersProvider))
      );
      console.log(
        "getBalance method exists:",
        typeof ethersProvider.getBalance === "function"
      );

      // Update state
      account.value = accountAddress;
      chainId.value = currentChainId;
      provider.value = markRaw(ethersProvider);
      signer.value = markRaw(ethersSigner);
      isConnected.value = true;

      // Fetch initial balance
      await fetchBalance();

      // Listen for account changes
      window.ethereum.on("accountsChanged", handleAccountsChanged);
      window.ethereum.on("chainChanged", handleChainChanged);

      // Start balance refresh
      startBalanceRefresh();

      return true;
    } catch (err) {
      error.value = err.message || "Failed to connect wallet";
      return false;
    } finally {
      isConnecting.value = false;
    }
  };

  const disconnectWallet = () => {
    // Remove event listeners
    if (window.ethereum) {
      window.ethereum.removeListener("accountsChanged", handleAccountsChanged);
      window.ethereum.removeListener("chainChanged", handleChainChanged);
    }

    // Reset state
    isConnected.value = false;
    account.value = null;
    chainId.value = null;
    provider.value = null;
    signer.value = null;
    error.value = null;
    stopBalanceRefresh(); // Stop balance refresh on disconnect
  };


  const handleAccountsChanged = (accounts) => {
    if (accounts.length === 0) {
      disconnectWallet();
    } else {
      account.value = accounts[0];
      fetchBalance(); // Fetch balance for new account
    }
  };

  const handleChainChanged = async (chainIdHex) => {
    try {
      console.log("Debug - handleChainChanged - chainIdHex:", chainIdHex);
      const newChainId = parseInt(chainIdHex, 16);
      console.log(
        "Debug - handleChainChanged - parsed newChainId:",
        newChainId
      );
      console.log(
        "Debug - handleChainChanged - newChainId type:",
        typeof newChainId
      );
      chainId.value = newChainId;
      console.log(
        "Debug - handleChainChanged - chainId.value after update:",
        chainId.value
      );

      // Re-setup provider and signer for new chain - Updated for v6
      if (window.ethereum) {
        const ethersProvider = new BrowserProvider(window.ethereum);
        const ethersSigner = await ethersProvider.getSigner();

        // Debug: Check if new provider has required methods
        console.log("New provider created after chain change:", ethersProvider);
        console.log(
          "New provider getBalance method exists:",
          typeof ethersProvider.getBalance === "function"
        );

        provider.value = markRaw(ethersProvider);
        signer.value = markRaw(ethersSigner);

        // Fetch balance with new provider
        await fetchBalance();
      }
    } catch (err) {
      console.error("Error handling chain change:", err);
      error.value = "Failed to update provider after chain change";
    }
  };

  // Auto-connect if already connected
  const checkConnection = async () => {
    try {
      if (window.ethereum && window.ethereum.selectedAddress) {
        await connectWallet();
      }
    } catch (err) {
      console.error("Error checking connection:", err);
      error.value = "Failed to check wallet connection";
    }
  };

  // Start periodic balance refresh when connected
  let balanceRefreshInterval = null;

  const startBalanceRefresh = () => {
    if (balanceRefreshInterval) clearInterval(balanceRefreshInterval);
    balanceRefreshInterval = setInterval(fetchBalance, 10000); // Refresh every 10 seconds
  };

  const stopBalanceRefresh = () => {
    if (balanceRefreshInterval) {
      clearInterval(balanceRefreshInterval);
      balanceRefreshInterval = null;
    }
  };

  return {
    // State
    isConnected,
    account,
    chainId,
    provider,
    signer,
    isConnecting,
    error,
    balance,

    // Getters
    formattedAddress,

    // Actions
    connectWallet,
    disconnectWallet,
    checkConnection,
    fetchBalance,
    refreshBalance, // Added refreshBalance to the return object
    startBalanceRefresh,
    stopBalanceRefresh,
  };
});