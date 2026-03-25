// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPerpEngine {
    event PositionOpened(address indexed trader, uint256 marketId, uint256 size, bool isLong);
    event PositionClosed(address indexed trader, uint256 marketId, uint256 size);
    event MarginDeposited(address indexed trader, uint256 amount);
    event MarginWithdrawn(address indexed trader, uint256 amount);

    function openPosition(uint256 marketId, uint256 size, bool isLong) external;
    function closePosition(uint256 marketId) external;
    function depositMargin(uint256 amount) external;
    function withdrawMargin(uint256 amount) external;
    function getPosition(address trader, uint256 marketId)
        external
        view
        returns (uint128 size, bool isLong, uint64 entryTimestamp);
    function marginOf(address trader) external view returns (uint256);
}
