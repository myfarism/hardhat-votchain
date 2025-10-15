const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("⏰ Setting voting session...");

  // Load contract address
  const contractInfo = JSON.parse(
    fs.readFileSync(path.join(__dirname, '../backend/src/config/contract.json'), 'utf8')
  );

  const VotingContract = await hre.ethers.getContractFactory("VotingContract");
  const contract = VotingContract.attach(contractInfo.contractAddress);

  // Set voting session (24 hours from now)
  const now = Math.floor(Date.now() / 1000);
  const startTime = now;
  const endTime = now + (24 * 60 * 60); // 24 hours

  const tx = await contract.setVotingSession(
    true, // active
    startTime,
    endTime,
    "Pemilihan Ketua BEM 2025"
  );
  await tx.wait();

  console.log("✅ Voting session set successfully!");
  console.log(`📅 Start time: ${new Date(startTime * 1000).toLocaleString()}`);
  console.log(`📅 End time: ${new Date(endTime * 1000).toLocaleString()}`);
  console.log(`✅ Status: Active`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });