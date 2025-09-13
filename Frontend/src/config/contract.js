// Contract addresses on Sepolia testnet
export const CONTRACT_ADDRESSES = {
  // Core contracts
  Lending: '0x61dc83cf166e238b62f92262252f352eed5b5bb0',
  PriceOracle: '0xbbc33e92fdd166e98ee40836c2f0cc2b1594f519',
  MockUSD: '0x7e1ba809f3ac9be868b38827afc6986780e12703',
}

// Contract ABIs (imported from JSON files)
export const CONTRACT_ABIS = {
  Lending: () => import('@/contract/Lending.json'),
  PriceOracle: () => import('@/contract/PriceOracle.json'),
  MockUSD: () => import('@/contract/Mock.json'),

}

// Network configuration
export const NETWORK_CONFIG = {
  SEPOLIA: {
    chainId: 11155111,
    name: 'Sepolia',
    rpcUrl: 'https://ethereum-sepolia-public.nodies.app',
    blockExplorer: 'https://sepolia.etherscan.io'
  }
}

// Default network
export const DEFAULT_NETWORK = NETWORK_CONFIG.SEPOLIA
