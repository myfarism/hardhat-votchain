const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  console.log("📋 Adding candidates to VotingContract...");

  // Load contract address
  const contractInfo = JSON.parse(
    fs.readFileSync(path.join(__dirname, '../backend/src/config/contract.json'), 'utf8')
  );

  const VotingContract = await hre.ethers.getContractFactory("VotingContract");
  const contract = VotingContract.attach(contractInfo.contractAddress);

  // Sample candidates data
  const candidates = [
    {
      id: 1,
      name: "Ahmad Fauzi",
      description: "Mahasiswa berprestasi dengan pengalaman organisasi",
      imageUrl: "https://example.com/ahmad.jpg",
      prodi: "Teknik Informatika"
    },
    {
      id: 2,
      name: "Siti Nurhaliza",
      description: "Aktivis kampus dan ketua BEM",
      imageUrl: "https://example.com/siti.jpg",
      prodi: "Teknik Informatika"
    },
    {
      id: 3,
      name: "Budi Santoso",
      description: "Juara lomba nasional dan internasional",
      imageUrl: "https://example.com/budi.jpg",
      prodi: "Sistem Informasi"
    },
    {
      id: 4,
      name: "Dewi Lestari",
      description: "Ketua UKM dan prestasi akademik",
      imageUrl: "https://example.com/dewi.jpg",
      prodi: "Sistem Informasi"
    }
  ];

  for (const candidate of candidates) {
    try {
      const tx = await contract.addCandidate(
        candidate.id,
        candidate.name,
        candidate.description,
        candidate.imageUrl,
        candidate.prodi
      );
      await tx.wait();
      console.log(`✅ Added candidate: ${candidate.name} (ID: ${candidate.id})`);
    } catch (error) {
      console.error(`❌ Error adding candidate ${candidate.name}:`, error.message);
    }
  }

  console.log("\n✅ All candidates added successfully!");
  
  // Verify
  const candidateCount = await contract.candidateCount();
  console.log(`📊 Total candidates: ${candidateCount}`);
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });