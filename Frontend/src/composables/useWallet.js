import { computed } from "vue";
import { useWalletStore } from "../stores/wallet";

export function useWallet() {
  const walletStore = useWalletStore();

  // Computed properties
  const isConnected = computed(() => walletStore.isConnected);
  const account = computed(() => walletStore.account);
  const chainId = computed(() => walletStore.chainId);
  const networkInfo = computed(() => walletStore.networkInfo);
  const formattedAddress = computed(() => walletStore.formattedAddress);
  const isConnecting = computed(() => walletStore.isConnecting);
  const error = computed(() => walletStore.error);
  const signer = computed(() => walletStore.signer);
  const provider = computed(() => walletStore.provider);
  const balance = computed(() => walletStore.balance);

  // Actions
  const connectWallet = async () => {
    return await walletStore.connectWallet();
  };

  const disconnectWallet = () => {
    walletStore.disconnectWallet();
  };

  // Auto-connect function (to be called from component)
  const checkConnection = () => {
    walletStore.checkConnection();
  };

  // Legacy function names for backward compatibility
  const connect = connectWallet;
  const disconnect = disconnectWallet;

  return {
    // State
    isConnected,
    account,
    chainId,
    networkInfo,
    formattedAddress,
    isConnecting,
    error,
    signer,
    provider,
    balance,

    // Actions
    connectWallet,
    disconnectWallet,
    connect,
    disconnect,
    checkConnection,
  };
}
