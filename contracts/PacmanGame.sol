// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract PacmanGame {
    address public owner;
    uint256 public registrationFee;
    uint256 public totalPlayers;
    uint256 public totalGamesPlayed;
    
    struct Player {
        string username;
        uint256 highScore;
        uint256 gamesPlayed;
        uint256 totalScore;
        bool isRegistered;
        uint256 registrationTime;
        uint256 lastGameTime;
    }
    
    struct GameSession {
        address player;
        uint256 score;
        uint256 timestamp;
        bool validated;
    }
    
    mapping(address => Player) public players;
    mapping(uint256 => address) public playerAddresses; // For ranking
    mapping(uint256 => GameSession) public gameSessions;
    
    address[] public registeredPlayers;
    uint256 public gameSessionCounter;
    
    event PlayerRegistered(address indexed player, string username, uint256 fee);
    event ScoreSubmitted(address indexed player, uint256 score, uint256 sessionId);
    event ScoreValidated(address indexed player, uint256 score, uint256 sessionId);
    event HighScoreUpdated(address indexed player, uint256 newHighScore);
    event RegistrationFeeUpdated(uint256 newFee);
    
    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function");
        _;
    }
    
    modifier onlyRegistered() {
        require(players[msg.sender].isRegistered, "Player must be registered");
        _;
    }
    
    modifier validScore(uint256 _score) {
        require(_score > 0, "Score must be greater than 0");
        require(_score <= 1000000, "Score seems unrealistic"); // Max score validation
        _;
    }
    
    constructor(uint256 _registrationFee) {
        owner = msg.sender;
        registrationFee = _registrationFee;
        totalPlayers = 0;
        totalGamesPlayed = 0;
        gameSessionCounter = 0;
    }
    
    // Player registration with fee
    function registerPlayer(string memory _username) external payable {
        require(!players[msg.sender].isRegistered, "Player already registered");
        require(msg.value >= registrationFee, "Insufficient registration fee");
        require(bytes(_username).length > 0, "Username cannot be empty");
        require(bytes(_username).length <= 32, "Username too long");
        
        players[msg.sender] = Player({
            username: _username,
            highScore: 0,
            gamesPlayed: 0,
            totalScore: 0,
            isRegistered: true,
            registrationTime: block.timestamp,
            lastGameTime: 0
        });
        
        playerAddresses[totalPlayers] = msg.sender;
        registeredPlayers.push(msg.sender);
        totalPlayers++;
        
        emit PlayerRegistered(msg.sender, _username, msg.value);
        
        // Refund excess payment
        if (msg.value > registrationFee) {
            payable(msg.sender).transfer(msg.value - registrationFee);
        }
    }
    
    // Submit score with validation
    function submitScore(uint256 _score) external onlyRegistered validScore(_score) {
        require(block.timestamp > players[msg.sender].lastGameTime + 10, "Too frequent submissions"); // 10 second cooldown
        
        gameSessionCounter++;
        gameSessions[gameSessionCounter] = GameSession({
            player: msg.sender,
            score: _score,
            timestamp: block.timestamp,
            validated: false
        });
        
        players[msg.sender].gamesPlayed++;
        players[msg.sender].totalScore += _score;
        players[msg.sender].lastGameTime = block.timestamp;
        totalGamesPlayed++;
        
        emit ScoreSubmitted(msg.sender, _score, gameSessionCounter);
        
        // Auto-validate and update high score if it's higher
        _validateAndUpdateScore(gameSessionCounter, _score);
    }
    
    // Internal function to validate and update score
    function _validateAndUpdateScore(uint256 _sessionId, uint256 _score) internal {
        gameSessions[_sessionId].validated = true;
        
        if (_score > players[msg.sender].highScore) {
            players[msg.sender].highScore = _score;
            emit HighScoreUpdated(msg.sender, _score);
        }
        
        emit ScoreValidated(msg.sender, _score, _sessionId);
    }
    
    // Get player information
    function getPlayer(address _playerAddress) external view returns (
        string memory username,
        uint256 highScore,
        uint256 gamesPlayed,
        uint256 totalScore,
        bool isRegistered,
        uint256 registrationTime
    ) {
        Player memory player = players[_playerAddress];
        return (
            player.username,
            player.highScore,
            player.gamesPlayed,
            player.totalScore,
            player.isRegistered,
            player.registrationTime
        );
    }
    
    // Get player's own information
    function getMyInfo() external view onlyRegistered returns (
        string memory username,
        uint256 highScore,
        uint256 gamesPlayed,
        uint256 totalScore,
        uint256 rank
    ) {
        Player memory player = players[msg.sender];
        uint256 playerRank = getPlayerRank(msg.sender);
        return (
            player.username,
            player.highScore,
            player.gamesPlayed,
            player.totalScore,
            playerRank
        );
    }
    
    // Get top players for leaderboard
    function getTopPlayers(uint256 _count) external view returns (
        address[] memory addresses,
        string[] memory usernames,
        uint256[] memory scores
    ) {
        require(_count > 0 && _count <= 100, "Invalid count range");
        
        uint256 actualCount = _count > totalPlayers ? totalPlayers : _count;
        
        addresses = new address[](actualCount);
        usernames = new string[](actualCount);
        scores = new uint256[](actualCount);
        
        // Create array of all players for sorting
        address[] memory allPlayers = new address[](totalPlayers);
        for (uint256 i = 0; i < totalPlayers; i++) {
            allPlayers[i] = registeredPlayers[i];
        }
        
        // Sort players by high score (bubble sort for simplicity)
        for (uint256 i = 0; i < totalPlayers - 1; i++) {
            for (uint256 j = 0; j < totalPlayers - i - 1; j++) {
                if (players[allPlayers[j]].highScore < players[allPlayers[j + 1]].highScore) {
                    address temp = allPlayers[j];
                    allPlayers[j] = allPlayers[j + 1];
                    allPlayers[j + 1] = temp;
                }
            }
        }
        
        // Fill return arrays with top players
        for (uint256 i = 0; i < actualCount; i++) {
            addresses[i] = allPlayers[i];
            usernames[i] = players[allPlayers[i]].username;
            scores[i] = players[allPlayers[i]].highScore;
        }
        
        return (addresses, usernames, scores);
    }
    
    // Get player rank
    function getPlayerRank(address _playerAddress) public view returns (uint256) {
        require(players[_playerAddress].isRegistered, "Player not registered");
        
        uint256 rank = 1;
        uint256 playerScore = players[_playerAddress].highScore;
        
        for (uint256 i = 0; i < totalPlayers; i++) {
            address currentPlayer = registeredPlayers[i];
            if (currentPlayer != _playerAddress && players[currentPlayer].highScore > playerScore) {
                rank++;
            }
        }
        
        return rank;
    }
    
    // Get total statistics
    function getGameStats() external view returns (
        uint256 totalPlayersCount,
        uint256 totalGamesCount,
        uint256 currentRegistrationFee
    ) {
        return (totalPlayers, totalGamesPlayed, registrationFee);
    }
    
    // Check if player is registered
    function isPlayerRegistered(address _playerAddress) external view returns (bool) {
        return players[_playerAddress].isRegistered;
    }
    
    // Get player's high score
    function getPlayerScore(address _playerAddress) external view returns (uint256) {
        return players[_playerAddress].highScore;
    }
    
    // Admin functions
    function setRegistrationFee(uint256 _newFee) external onlyOwner {
        registrationFee = _newFee;
        emit RegistrationFeeUpdated(_newFee);
    }
    
    function withdrawFees() external onlyOwner {
        uint256 balance = address(this).balance;
        require(balance > 0, "No fees to withdraw");
        payable(owner).transfer(balance);
    }
    
    function getContractBalance() external view onlyOwner returns (uint256) {
        return address(this).balance;
    }
    
    // Emergency functions
    function transferOwnership(address _newOwner) external onlyOwner {
        require(_newOwner != address(0), "Invalid new owner address");
        owner = _newOwner;
    }
    
    // Manually validate a score (admin only, for dispute resolution)
    function adminValidateScore(uint256 _sessionId, bool _isValid) external onlyOwner {
        require(_sessionId <= gameSessionCounter, "Invalid session ID");
        GameSession storage session = gameSessions[_sessionId];
        require(!session.validated, "Score already validated");
        
        if (_isValid) {
            _validateAndUpdateScore(_sessionId, session.score);
        } else {
            // Mark as validated but don't update high score
            session.validated = true;
        }
    }
    
    // Get game session details
    function getGameSession(uint256 _sessionId) external view returns (
        address player,
        uint256 score,
        uint256 timestamp,
        bool validated
    ) {
        require(_sessionId <= gameSessionCounter, "Invalid session ID");
        GameSession memory session = gameSessions[_sessionId];
        return (session.player, session.score, session.timestamp, session.validated);
    }
    
    // Fallback function to receive ETH
    receive() external payable {}
}

