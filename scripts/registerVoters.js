const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("👥 Registering voters to VotingContract...");

  // Load contract address
  const contractInfo = JSON.parse(
    fs.readFileSync(path.join(__dirname, '../backend/src/config/contract.json'), 'utf8')
  );

  const VotingContract = await hre.ethers.getContractFactory("VotingContract");
  const contract = VotingContract.attach(contractInfo.contractAddress);

  // Get test accounts
  const [owner, voter1, voter2, voter3, voter4] = await hre.ethers.getSigners();

  // Sample voters data
  const voters = [
    {
      address: voter1.address,
      email: "voter1@university.ac.id",
      username: "voter1",
      nim: "2021001",
      prodi: "Teknik Informatika"
    },
    {
      address: voter2.address,
      email: "voter2@university.ac.id",
      username: "voter2",
      nim: "2021002",
      prodi: "Teknik Informatika"
    },
    {
      address: voter3.address,
      email: "voter3@university.ac.id",
      username: "voter3",
      nim: "2021003",
      prodi: "Sistem Informasi"
    },
    {
      address: voter4.address,
      email: "voter4@university.ac.id",
      username: "voter4",
      nim: "2021004",
      prodi: "Sistem Informasi"
    }
  ];

  for (const voter of voters) {
    try {
      const tx = await contract.registerVoter(
        voter.address,
        voter.email,
        voter.username,
        voter.nim,
        voter.prodi
      );
      await tx.wait();
      console.log(`✅ Registered voter: ${voter.username} (${voter.email})`);
    } catch (error) {
      console.error(`❌ Error registering voter ${voter.username}:`, error.message);
    }
  }

  // Save voter addresses for testing
  fs.writeFileSync(
    path.join(__dirname, '../backend/src/config/voters.json'),
    JSON.stringify(voters, null, 2)
  );

  console.log("\n✅ All voters registered successfully!");
  console.log("💾 Voter addresses saved to backend/src/config/voters.json");
  
  // Verify
  const voterCount = await contract.voterCount();
  console.log(`📊 Total registered voters: ${voterCount}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });