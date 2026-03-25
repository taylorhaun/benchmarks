// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IRewardSplitter {
    event RewardsDistributed(uint256 totalAmount, uint256 recipientCount);
    event RewardClaimed(address indexed user, uint256 amount);
    event RecipientAdded(address indexed user, uint256 weight);
    event RecipientRemoved(address indexed user);

    function distribute(uint256 amount) external;
    function claim() external returns (uint256);
    function pendingRewards(address user) external view returns (uint256);
    function addRecipient(address user, uint256 weight) external;
    function removeRecipient(address user) external;
}
