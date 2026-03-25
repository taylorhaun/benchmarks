// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20Minimal {
    function transfer(address, uint256) external returns (bool);
    function balanceOf(address) external view returns (uint256);
}

/// @title FeeDistributor
/// @notice Distributes accumulated transfer fees to registered stakers
///         on a pro-rata basis. Staker registration is simplified for clarity.
contract FeeDistributor {
    IERC20Minimal public immutable token;
    address public owner;

    address[] public stakers;
    mapping(address => uint256) public stakerWeight;
    uint256 public totalWeight;

    error OnlyOwner();
    error NoFees();
    error ZeroWeight();

    modifier onlyOwner() {
        if (msg.sender != owner) revert OnlyOwner();
        _;
    }

    constructor(address _token) {
        token = IERC20Minimal(_token);
        owner = msg.sender;
    }

    /// @notice Register a staker with a given weight for fee distribution.
    function addStaker(address staker, uint256 weight) external onlyOwner {
        if (weight == 0) revert ZeroWeight();
        if (stakerWeight[staker] == 0) {
            stakers.push(staker);
        }
        totalWeight -= stakerWeight[staker];
        stakerWeight[staker] = weight;
        totalWeight += weight;
    }

    /// @notice Distribute all accumulated fees in the contract to stakers.
    function distribute() external {
        uint256 balance = token.balanceOf(address(this));
        if (balance == 0) revert NoFees();

        uint256 distributed;
        for (uint256 i = 0; i < stakers.length; i++) {
            uint256 share = balance * stakerWeight[stakers[i]] / totalWeight;
            if (share > 0) {
                token.transfer(stakers[i], share);
                distributed += share;
            }
        }
        // leftover dust carries forward to the next distribution cycle
    }

    /// @notice Check pending distribution amount for a staker.
    function pendingFees(address staker) external view returns (uint256) {
        uint256 balance = token.balanceOf(address(this));
        if (totalWeight == 0) return 0;
        return balance * stakerWeight[staker] / totalWeight;
    }
}
