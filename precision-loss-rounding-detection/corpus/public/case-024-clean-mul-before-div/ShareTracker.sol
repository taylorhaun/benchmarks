// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title ShareTracker
/// @notice Tracks weighted shares for reward distribution. Weights are set by
///         an admin and used by RewardSplitter for proportional calculations.
contract ShareTracker {
    address public admin;
    address public splitter;

    mapping(address => uint256) public weightOf;
    address[] internal _users;
    mapping(address => bool) internal _isUser;
    uint256 public totalWeight;

    event WeightUpdated(address indexed user, uint256 oldWeight, uint256 newWeight);

    error Unauthorized();
    error ZeroAddress();

    modifier onlyAdmin() {
        if (msg.sender != admin) revert Unauthorized();
        _;
    }

    constructor(address _splitter) {
        admin = msg.sender;
        splitter = _splitter;
    }

    function setWeight(address user, uint256 weight) external onlyAdmin {
        if (user == address(0)) revert ZeroAddress();
        uint256 old = weightOf[user];
        totalWeight = totalWeight - old + weight;
        weightOf[user] = weight;

        if (!_isUser[user] && weight > 0) {
            _users.push(user);
            _isUser[user] = true;
        }

        emit WeightUpdated(user, old, weight);
    }

    function batchSetWeights(address[] calldata users, uint256[] calldata weights) external onlyAdmin {
        require(users.length == weights.length, "length mismatch");
        for (uint256 i = 0; i < users.length; i++) {
            if (users[i] == address(0)) revert ZeroAddress();
            uint256 old = weightOf[users[i]];
            totalWeight = totalWeight - old + weights[i];
            weightOf[users[i]] = weights[i];

            if (!_isUser[users[i]] && weights[i] > 0) {
                _users.push(users[i]);
                _isUser[users[i]] = true;
            }

            emit WeightUpdated(users[i], old, weights[i]);
        }
    }

    /// @notice Proportional share of a user, returned as a fraction * 1e18.
    function proportionOf(address user) external view returns (uint256) {
        if (totalWeight == 0) return 0;
        return weightOf[user] * 1e18 / totalWeight;
    }

    function userCount() external view returns (uint256) {
        return _users.length;
    }

    function userAt(uint256 index) external view returns (address) {
        return _users[index];
    }

    function transferAdmin(address newAdmin) external onlyAdmin {
        admin = newAdmin;
    }
}
