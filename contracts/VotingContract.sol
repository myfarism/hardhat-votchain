// SPDX-License-Identifier: MIT
pragma solidity ^0.8.28;

/**
 * @title VotingContract
 * @dev Enhanced voting contract dengan ECDSA signature verification dan transparency features
 * @author Sistem Voting Blockchain - Transparansi dan Keamanan Data
 */
contract VotingContract {
    address public owner;
    
    // Structs untuk data voting
    struct Candidate {
        uint256 id;
        string name;
        string description;
        string imageUrl;
        string prodi;
        uint256 voteCount;
        bool isActive;
        uint256 createdAt;
        bytes32 dataHash; // Hash untuk verifikasi integritas data
    }
    
    struct Vote {
        address voter;
        uint256 candidateId;
        string voterProdi;
        uint256 timestamp;
        bytes32 messageHash; // SHA-256 hash dari vote message
        bytes signature; // ECDSA signature untuk autentikasi
        bool verified; // Status verifikasi signature
    }
    
    struct Voter {
        address walletAddress;
        string email;
        string username;
        string nim;
        string prodi;
        bool hasVoted;
        uint256 votedCandidateId;
        uint256 voteTimestamp;
        bool isRegistered;
        bytes32 registrationHash; // Hash untuk verifikasi registrasi
    }
    
    struct VotingSession {
        uint256 startTime;
        uint256 endTime;
        bool isActive;
        string sessionName;
        bytes32 sessionHash;
    }
    
    // State variables untuk transparansi
    mapping(uint256 => Candidate) public candidates;
    mapping(address => Voter) public voters;
    mapping(string => bool) public emailRegistered;
    mapping(string => bool) public nimRegistered;
    mapping(string => uint256[]) public candidatesByProdi;
    mapping(bytes32 => bool) public usedMessageHashes; // Prevent replay attacks
    
    Vote[] public votes;
    uint256 public candidateCount;
    uint256 public totalVotes;
    uint256 public voterCount;
    
    VotingSession public currentSession;
    
    // Events untuk transparansi dan monitoring
    event CandidateAdded(
        uint256 indexed candidateId, 
        string name, 
        string prodi, 
        bytes32 dataHash,
        uint256 timestamp
    );
    
    event VoterRegistered(
        address indexed voter, 
        string email, 
        string prodi, 
        bytes32 registrationHash,
        uint256 timestamp
    );
    
    event VoteCasted(
        address indexed voter, 
        uint256 indexed candidateId, 
        string prodi, 
        bytes32 messageHash,
        bytes signature,
        bool signatureVerified,
        uint256 timestamp
    );
    
    event VotingSessionUpdated(
        bool active, 
        uint256 startTime, 
        uint256 endTime, 
        string sessionName,
        uint256 timestamp
    );
    
    event SignatureVerified(
        address indexed voter,
        bytes32 messageHash,
        bool isValid,
        uint256 timestamp
    );
    
    event TransparencyAudit(
        string action,
        address indexed actor,
        bytes32 dataHash,
        uint256 timestamp
    );
    
    // Modifiers untuk security dan validation
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    modifier votingIsActive() {
        require(currentSession.isActive, "Voting is not active");
        require(block.timestamp >= currentSession.startTime, "Voting has not started yet");
        require(block.timestamp <= currentSession.endTime, "Voting has ended");
        _;
    }
    
    modifier hasNotVoted() {
        require(!voters[msg.sender].hasVoted, "You have already voted");
        _;
    }
    
    modifier isRegisteredVoter() {
        require(voters[msg.sender].isRegistered, "You are not registered to vote");
        _;
    }
    
    modifier validCandidate(uint256 _candidateId) {
        require(_candidateId > 0 && _candidateId <= candidateCount, "Invalid candidate ID");
        require(candidates[_candidateId].isActive, "Candidate is not active");
        _;
    }
    
    modifier noReplayAttack(bytes32 _messageHash) {
        require(!usedMessageHashes[_messageHash], "Message hash already used");
        _;
    }
    
    constructor() {
        owner = msg.sender;
        currentSession.isActive = false;
        candidateCount = 0;
        totalVotes = 0;
        voterCount = 0;
        
        // Initialize default voting session
        currentSession = VotingSession({
            startTime: 0,
            endTime: 0,
            isActive: false,
            sessionName: "Default Session",
            sessionHash: keccak256(abi.encodePacked("default", block.timestamp))
        });
        
        emit TransparencyAudit(
            "CONTRACT_DEPLOYED",
            msg.sender,
            keccak256(abi.encodePacked("VotingContract", block.timestamp)),
            block.timestamp
        );
    }
    
    /**
     * @dev Add candidate dengan hash verification untuk integritas data
     */
    function addCandidate(
        uint256 _id,
        string memory _name,
        string memory _description,
        string memory _imageUrl,
        string memory _prodi
    ) public onlyOwner {
        require(_id > 0, "ID must be greater than 0");
        require(candidates[_id].id == 0, "Candidate ID already exists");
        require(bytes(_name).length > 0, "Name cannot be empty");
        require(bytes(_prodi).length > 0, "Prodi cannot be empty");

        // Update counter hanya jika id baru lebih besar dari candidateCount
        if (_id > candidateCount) {
            candidateCount = _id;
        }

        // Generate hash untuk integritas data
        bytes32 dataHash = keccak256(
            abi.encodePacked(
                _id,
                _name,
                _description,
                _imageUrl,
                _prodi,
                block.timestamp
            )
        );

        candidates[_id] = Candidate({
            id: _id,
            name: _name,
            description: _description,
            imageUrl: _imageUrl,
            prodi: _prodi,
            voteCount: 0,
            isActive: true,
            createdAt: block.timestamp,
            dataHash: dataHash
        });

        candidatesByProdi[_prodi].push(_id);

        emit CandidateAdded(_id, _name, _prodi, dataHash, block.timestamp);
        emit TransparencyAudit(
            "CANDIDATE_ADDED",
            msg.sender,
            dataHash,
            block.timestamp
        );
    }
    
    /**
     * @dev Register voter dengan hash verification
     */
    function registerVoter(
        address _voterAddress,
        string memory _email,
        string memory _username,
        string memory _nim,
        string memory _prodi
    ) public onlyOwner {
        require(!emailRegistered[_email], "Email already registered");
        require(!nimRegistered[_nim], "NIM already registered");
        require(!voters[_voterAddress].isRegistered, "Voter already registered");
        require(_voterAddress != address(0), "Invalid voter address");
        
        // Generate registration hash untuk verifikasi
        bytes32 registrationHash = keccak256(abi.encodePacked(
            _voterAddress,
            _email,
            _username,
            _nim,
            _prodi,
            block.timestamp
        ));
        
        voters[_voterAddress] = Voter({
            walletAddress: _voterAddress,
            email: _email,
            username: _username,
            nim: _nim,
            prodi: _prodi,
            hasVoted: false,
            votedCandidateId: 0,
            voteTimestamp: 0,
            isRegistered: true,
            registrationHash: registrationHash
        });
        
        emailRegistered[_email] = true;
        nimRegistered[_nim] = true;
        voterCount++;
        
        emit VoterRegistered(_voterAddress, _email, _prodi, registrationHash, block.timestamp);
        emit TransparencyAudit(
            "VOTER_REGISTERED",
            msg.sender,
            registrationHash,
            block.timestamp
        );
    }
    
    /**
     * @dev Vote dengan ECDSA signature verification
     */
    function vote(
        uint256 _candidateId,
        bytes32 _messageHash,
        bytes memory _signature
    ) public 
        votingIsActive 
        hasNotVoted 
        isRegisteredVoter 
        validCandidate(_candidateId)
        noReplayAttack(_messageHash)
    {
        Voter storage voter = voters[msg.sender];
        require(
            keccak256(abi.encodePacked(candidates[_candidateId].prodi)) == 
            keccak256(abi.encodePacked(voter.prodi)), 
            "You can only vote for candidates in your prodi"
        );
        
        // Verify ECDSA signature
        bool signatureValid = verifySignature(_messageHash, _signature, msg.sender);
        
        emit SignatureVerified(msg.sender, _messageHash, signatureValid, block.timestamp);
        
        // Record vote even if signature verification fails (for transparency)
        // but mark verification status
        votes.push(Vote({
            voter: msg.sender,
            candidateId: _candidateId,
            voterProdi: voter.prodi,
            timestamp: block.timestamp,
            messageHash: _messageHash,
            signature: _signature,
            verified: signatureValid
        }));
        
        // Update candidate vote count only if signature is valid
        if (signatureValid) {
            candidates[_candidateId].voteCount++;
            totalVotes++;
        }
        
        // Update voter status
        voter.hasVoted = true;
        voter.votedCandidateId = _candidateId;
        voter.voteTimestamp = block.timestamp;
        
        // Mark message hash as used to prevent replay attacks
        usedMessageHashes[_messageHash] = true;
        
        emit VoteCasted(
            msg.sender, 
            _candidateId, 
            voter.prodi, 
            _messageHash,
            _signature,
            signatureValid,
            block.timestamp
        );
        
        emit TransparencyAudit(
            "VOTE_CASTED",
            msg.sender,
            _messageHash,
            block.timestamp
        );
    }
    
    /**
     * @dev Verify ECDSA signature
     * @param _messageHash Hash of the original message
     * @param _signature ECDSA signature
     * @param _expectedSigner Expected signer address
     * @return bool True if signature is valid
     */
    function verifySignature(
        bytes32 _messageHash,
        bytes memory _signature,
        address _expectedSigner
    ) public pure returns (bool) {
        if (_signature.length != 65) {
            return false;
        }
        
        bytes32 r;
        bytes32 s;
        uint8 v;
        
        assembly {
            r := mload(add(_signature, 32))
            s := mload(add(_signature, 64))
            v := byte(0, mload(add(_signature, 96)))
        }
        
        if (v < 27) {
            v += 27;
        }
        
        if (v != 27 && v != 28) {
            return false;
        }
        
        // Ethereum signed message hash
        bytes32 ethSignedMessageHash = keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n32", _messageHash)
        );
        
        address recoveredSigner = ecrecover(ethSignedMessageHash, v, r, s);
        return recoveredSigner == _expectedSigner;
    }
    
    /**
     * @dev Set voting session status dengan security checks
     */
    function setVotingSession(
        bool _active, 
        uint256 _startTime, 
        uint256 _endTime,
        string memory _sessionName
    ) public onlyOwner {
        require(_endTime > _startTime, "End time must be after start time");
        
        bytes32 sessionHash = keccak256(abi.encodePacked(
            _sessionName,
            _startTime,
            _endTime,
            block.timestamp
        ));
        
        currentSession = VotingSession({
            startTime: _startTime,
            endTime: _endTime,
            isActive: _active,
            sessionName: _sessionName,
            sessionHash: sessionHash
        });
        
        emit VotingSessionUpdated(_active, _startTime, _endTime, _sessionName, block.timestamp);
        emit TransparencyAudit(
            "VOTING_SESSION_UPDATED",
            msg.sender,
            sessionHash,
            block.timestamp
        );
    }
    
    /**
     * @dev Deactivate candidate dengan audit trail
     */
    function deactivateCandidate(uint256 _candidateId) public onlyOwner {
        require(_candidateId > 0 && _candidateId <= candidateCount, "Invalid candidate ID");
        
        candidates[_candidateId].isActive = false;
        
        bytes32 auditHash = keccak256(abi.encodePacked(
            "DEACTIVATE_CANDIDATE",
            _candidateId,
            block.timestamp
        ));
        
        emit TransparencyAudit(
            "CANDIDATE_DEACTIVATED",
            msg.sender,
            auditHash,
            block.timestamp
        );
    }
    
    // View functions untuk transparency dan data access
    
    /**
     * @dev Get candidate information dengan verification hash
     */
    function getCandidate(uint256 _candidateId) public view returns (
        uint256 id,
        string memory name,
        string memory description,
        string memory imageUrl,
        string memory prodi,
        uint256 voteCount,
        bool isActive,
        uint256 createdAt,
        bytes32 dataHash
    ) {
        require(_candidateId > 0 && _candidateId <= candidateCount, "Invalid candidate ID");
        Candidate memory candidate = candidates[_candidateId];
        return (
            candidate.id,
            candidate.name,
            candidate.description,
            candidate.imageUrl,
            candidate.prodi,
            candidate.voteCount,
            candidate.isActive,
            candidate.createdAt,
            candidate.dataHash
        );
    }
    
    /**
     * @dev Get voter information dengan verification
     */
    function getVoterInfo(address _voterAddress) public view returns (
        string memory email,
        string memory username,
        string memory nim,
        string memory prodi,
        bool hasVoted,
        uint256 votedCandidateId,
        uint256 voteTimestamp,
        bytes32 registrationHash,
        bool isRegistered
    ) {
        Voter memory voter = voters[_voterAddress];
        return (
            voter.email,
            voter.username,
            voter.nim,
            voter.prodi,
            voter.hasVoted,
            voter.votedCandidateId,
            voter.voteTimestamp,
            voter.registrationHash,
            voter.isRegistered
        );
    }
    
    /**
     * @dev Get vote details untuk audit dan verification
     */
    function getVoteDetails(uint256 _voteIndex) public view returns (
        address voter,
        uint256 candidateId,
        string memory voterProdi,
        uint256 timestamp,
        bytes32 messageHash,
        bytes memory signature,
        bool verified
    ) {
        require(_voteIndex < votes.length, "Invalid vote index");
        Vote memory voteData = votes[_voteIndex];
        return (
            voteData.voter,
            voteData.candidateId,
            voteData.voterProdi,
            voteData.timestamp,
            voteData.messageHash,
            voteData.signature,
            voteData.verified
        );
    }
    
    /**
     * @dev Get candidates by prodi untuk filtering
     */
    function getCandidatesByProdi(string memory _prodi) public view returns (uint256[] memory) {
        return candidatesByProdi[_prodi];
    }
    
    /**
     * @dev Get voting results dengan verification status
     */
    function getVotingResults(string memory _prodi) public view returns (
        uint256[] memory candidateIds,
        uint256[] memory voteCounts,
        string[] memory candidateNames,
        bool[] memory verificationStatus
    ) {
        uint256[] memory prodiCandidates = candidatesByProdi[_prodi];
        uint256 activeCount = 0;
        
        // Count active candidates
        for (uint256 i = 0; i < prodiCandidates.length; i++) {
            if (candidates[prodiCandidates[i]].isActive) {
                activeCount++;
            }
        }
        
        candidateIds = new uint256[](activeCount);
        voteCounts = new uint256[](activeCount);
        candidateNames = new string[](activeCount);
        verificationStatus = new bool[](activeCount);
        
        uint256 index = 0;
        for (uint256 i = 0; i < prodiCandidates.length; i++) {
            uint256 candidateId = prodiCandidates[i];
            if (candidates[candidateId].isActive) {
                candidateIds[index] = candidateId;
                voteCounts[index] = candidates[candidateId].voteCount;
                candidateNames[index] = candidates[candidateId].name;
                verificationStatus[index] = true; // All active candidates are verified
                index++;
            }
        }
        
        return (candidateIds, voteCounts, candidateNames, verificationStatus);
    }
    
    /**
     * @dev Get total votes by prodi
     */
    function getTotalVotesByProdi(string memory _prodi) public view returns (uint256) {
        uint256[] memory prodiCandidates = candidatesByProdi[_prodi];
        uint256 totalProdiVotes = 0;
        
        for (uint256 i = 0; i < prodiCandidates.length; i++) {
            if (candidates[prodiCandidates[i]].isActive) {
                totalProdiVotes += candidates[prodiCandidates[i]].voteCount;
            }
        }
        
        return totalProdiVotes;
    }
    
    /**
     * @dev Get voting session status
     */
    function getVotingStatus() public view returns (
        bool active,
        uint256 startTime,
        uint256 endTime,
        uint256 currentTime,
        string memory sessionName,
        bytes32 sessionHash
    ) {
        return (
            currentSession.isActive,
            currentSession.startTime,
            currentSession.endTime,
            block.timestamp,
            currentSession.sessionName,
            currentSession.sessionHash
        );
    }
    
    /**
     * @dev Get contract statistics untuk monitoring
     */
    function getContractStats() public view returns (
        uint256 totalCandidates,
        uint256 totalRegisteredVoters,
        uint256 totalVotesCount,
        uint256 totalVerifiedVotes,
        uint256 contractDeployTime
    ) {
        uint256 verifiedVotes = 0;
        for (uint256 i = 0; i < votes.length; i++) {
            if (votes[i].verified) {
                verifiedVotes++;
            }
        }
        
        return (
            candidateCount,
            voterCount,
            totalVotes,
            verifiedVotes,
            block.timestamp // Contract deploy time approximation
        );
    }
    
    /**
     * @dev Verify message hash untuk anti-replay check
     */
    function isMessageHashUsed(bytes32 _messageHash) public view returns (bool) {
        return usedMessageHashes[_messageHash];
    }
    
    /**
     * @dev Get all votes (for admin audit)
     */
    function getAllVotes() public view returns (Vote[] memory) {
        return votes;
    }
    
    /**
     * @dev Emergency function untuk pause voting
     */
    function emergencyPause() public onlyOwner {
        currentSession.isActive = false;
        
        emit TransparencyAudit(
            "EMERGENCY_PAUSE",
            msg.sender,
            keccak256(abi.encodePacked("EMERGENCY", block.timestamp)),
            block.timestamp
        );
    }
    
    /**
     * @dev Get transparency hash untuk external verification
     */
    function getTransparencyHash() public view returns (bytes32) {
        return keccak256(abi.encodePacked(
            candidateCount,
            totalVotes,
            voterCount,
            currentSession.sessionHash,
            block.timestamp
        ));
    }
}