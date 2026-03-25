// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IRewardSplitter} from "./interfaces/IRewardSplitter.sol";

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IShareTracker {
    function weightOf(address user) external view returns (uint256);
    function totalWeight() external view returns (uint256);
}

/// @title RewardSplitter
/// @notice Distributes reward tokens proportionally to weighted recipients.
contract RewardSplitter is IRewardSplitter {
    IERC20 public immutable rewardToken;
    IShareTracker public shareTracker;
    address public admin;
    uint256 public cumulativePerWeight;
    uint256 internal constant PRECISION = 1e18;
    struct State { uint256 checkpoint; uint256 accrued; }
    mapping(address => State) internal _s;

    error Unauthorized();
    error ZeroAmount();
    error NothingToClaim();
    modifier onlyAdmin() { if (msg.sender != admin) revert Unauthorized(); _; }

    constructor(address _token, address _tracker) {
        rewardToken = IERC20(_token); shareTracker = IShareTracker(_tracker); admin = msg.sender;
    }

    function _sync(address user) internal {
        uint256 w = shareTracker.weightOf(user);
        State storage st = _s[user];
        if (w > 0) st.accrued += w * (cumulativePerWeight - st.checkpoint) / PRECISION;
        st.checkpoint = cumulativePerWeight;
    }

    function distribute(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        uint256 tw = shareTracker.totalWeight();
        if (tw == 0) return;
        rewardToken.transferFrom(msg.sender, address(this), amount);
        cumulativePerWeight += amount * PRECISION / tw;
        emit RewardsDistributed(amount, 0);
    }

    function claim() external returns (uint256 reward) {
        _sync(msg.sender);
        reward = _s[msg.sender].accrued;
        if (reward == 0) revert NothingToClaim();
        _s[msg.sender].accrued = 0;
        rewardToken.transfer(msg.sender, reward);
        emit RewardClaimed(msg.sender, reward);
    }

    function pendingRewards(address user) external view returns (uint256) {
        uint256 w = shareTracker.weightOf(user);
        State storage st = _s[user];
        uint256 owed = w > 0 ? w * (cumulativePerWeight - st.checkpoint) / PRECISION : 0;
        return st.accrued + owed;
    }

    function addRecipient(address user, uint256 weight) external onlyAdmin {
        _sync(user); emit RecipientAdded(user, weight);
    }
    function removeRecipient(address user) external onlyAdmin {
        _sync(user); emit RecipientRemoved(user);
    }
}
