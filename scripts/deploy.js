const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("🚀 Deploying VotingContract...");

  // Deploy contract
  const VotingContract = await hre.ethers.getContractFactory("VotingContract");
  const votingContract = await VotingContract.deploy();
  await votingContract.waitForDeployment();

  const contractAddress = await votingContract.getAddress();
  console.log("✅ VotingContract deployed to:", contractAddress);

  // Get deployer account
  const [deployer] = await hre.ethers.getSigners();
  console.log("📝 Deployed by:", deployer.address);
  console.log("💰 Account balance:", hre.ethers.formatEther(await hre.ethers.provider.getBalance(deployer.address)), "ETH");

  // Save contract address and ABI to backend config
  const deploymentInfo = {
    contractAddress: contractAddress,
    deployerAddress: deployer.address,
    network: hre.network.name,
    deployedAt: new Date().toISOString()
  };

  // Create backend config directory if not exists
  const configDir = path.join(__dirname, '../backend/src/config');
  if (!fs.existsSync(configDir)) {
    fs.mkdirSync(configDir, { recursive: true });
  }

  // Save deployment info
  fs.writeFileSync(
    path.join(configDir, 'contract.json'),
    JSON.stringify(deploymentInfo, null, 2)
  );

  // Copy ABI
  const artifactPath = path.join(__dirname, '../artifacts/contracts/VotingContract.sol/VotingContract.json');
  const artifact = JSON.parse(fs.readFileSync(artifactPath, 'utf8'));
  fs.writeFileSync(
    path.join(configDir, 'VotingContract.abi.json'),
    JSON.stringify(artifact.abi, null, 2)
  );

  console.log("💾 Contract info saved to backend/src/config/");
  console.log("\n📄 Next steps:");
  console.log("1. Update backend/.env with CONTRACT_ADDRESS");
  console.log("2. Run: node scripts/addCandidates.js");
  console.log("3. Run: node scripts/registerVoters.js");
  console.log("4. Start backend: cd backend && npm start");
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
