require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: {
    version: "0.8.19",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200
      }
    }
  },
  networks: {
    "hemi-sepolia": {
      url: process.env.HEMI_SEPOLIA_RPC_URL || "https://hemi-testnet.drpc.org",
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      chainId: 743111,
      gasPrice: "auto",
      gas: "auto"
    }
  },
  etherscan: {
    apiKey: {
      "hemi-sepolia": "abc" // Placeholder, Hemi might not have etherscan integration yet
    },
    customChains: [
      {
        network: "hemi-sepolia",
        chainId: 743111,
        urls: {
          apiURL: "https://explorer.hemi.xyz/api",
          browserURL: "https://explorer.hemi.xyz"
        }
      }
    ]
  }
};

