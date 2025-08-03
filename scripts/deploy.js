const { ethers } = require("hardhat");

async function main() {
  console.log("Deploying PacmanGame contract to Hemi Sepolia...");

  // Get the deployer account
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);

  // Check balance
  const balance = await deployer.provider.getBalance(deployer.address);
  console.log("Account balance:", ethers.formatEther(balance), "ETH");

  // Set registration fee to 0.001 ETH (1000000000000000 wei)
  const registrationFee = ethers.parseEther("0.001");
  console.log("Registration fee set to:", ethers.formatEther(registrationFee), "ETH");

  // Deploy the contract
  const PacmanGame = await ethers.getContractFactory("PacmanGame");
  const pacmanGame = await PacmanGame.deploy(registrationFee);

  await pacmanGame.waitForDeployment();

  const contractAddress = await pacmanGame.getAddress();
  console.log("PacmanGame deployed to:", contractAddress);

  // Verify deployment
  console.log("Verifying deployment...");
  const owner = await pacmanGame.owner();
  const fee = await pacmanGame.registrationFee();
  
  console.log("Contract owner:", owner);
  console.log("Registration fee:", ethers.formatEther(fee), "ETH");
  console.log("Total players:", await pacmanGame.totalPlayers());

  // Save deployment info
  const deploymentInfo = {
    contractAddress: contractAddress,
    deployer: deployer.address,
    registrationFee: ethers.formatEther(fee),
    network: "hemi-sepolia",
    chainId: 743111,
    deploymentTime: new Date().toISOString(),
    transactionHash: pacmanGame.deploymentTransaction().hash
  };

  console.log("\n=== DEPLOYMENT SUCCESSFUL ===");
  console.log("Contract Address:", contractAddress);
  console.log("Network: Hemi Sepolia (Chain ID: 743111)");
  console.log("Registration Fee:", ethers.formatEther(fee), "ETH");
  console.log("Transaction Hash:", pacmanGame.deploymentTransaction().hash);
  console.log("===============================");

  return deploymentInfo;
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Deployment failed:", error);
    process.exit(1);
  });

