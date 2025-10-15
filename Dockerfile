# Gunakan image Node.js versi LTS
FROM node:20

# Tentukan direktori kerja
WORKDIR /app

# Salin file package.json & package-lock.json
COPY package*.json ./

# Install dependencies
RUN npm install

# Salin semua file project
COPY . .

# Compile contract saat build image
RUN npx hardhat compile

# Buat folder untuk menyimpan blockchain state
RUN mkdir -p /app/hardhat-data

# Expose port default Hardhat Node
EXPOSE 8545

# Jalankan Hardhat node dengan penyimpanan persistent
CMD npx hardhat node --hostname 0.0.0.0 --port 8545 --datadir /app/hardhat-data &
# Tunggu node siap, lalu deploy contract
    sleep 5 && \
    npx hardhat run scripts/deploy.js --network localhost && \
    tail -f /dev/null
