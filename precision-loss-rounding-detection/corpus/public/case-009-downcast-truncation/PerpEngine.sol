// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPerpEngine} from "./interfaces/IPerpEngine.sol";
import {MarginManager} from "./MarginManager.sol";

/// @title PerpEngine
/// @notice Perpetual futures engine with gas-efficient packed position storage.
contract PerpEngine is IPerpEngine {
    IERC20 public immutable collateral;
    MarginManager public immutable marginManager;

    struct Position { uint128 size; bool isLong; uint64 entryTimestamp; }

    mapping(address => mapping(uint256 => Position)) internal positions;
    mapping(address => uint256) public marginOf;

    error ZeroSize();
    error PositionAlreadyOpen();
    error NoOpenPosition();
    error InsufficientMargin();
    error ZeroAmount();

    constructor(address _collateral, address _marginManager) {
        collateral = IERC20(_collateral);
        marginManager = MarginManager(_marginManager);
    }

    /// @inheritdoc IPerpEngine
    function depositMargin(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        collateral.transferFrom(msg.sender, address(this), amount);
        marginOf[msg.sender] += amount;
        emit MarginDeposited(msg.sender, amount);
    }

    /// @inheritdoc IPerpEngine
    function withdrawMargin(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        if (amount > marginOf[msg.sender]) revert InsufficientMargin();
        marginOf[msg.sender] -= amount;
        collateral.transfer(msg.sender, amount);
        emit MarginWithdrawn(msg.sender, amount);
    }

    /// @inheritdoc IPerpEngine
    function openPosition(uint256 marketId, uint256 size, bool isLong) external {
        if (size == 0) revert ZeroSize();
        Position storage pos = positions[msg.sender][marketId];
        if (pos.size > 0) revert PositionAlreadyOpen();
        marginManager.checkInitialMargin(marginOf[msg.sender], size, marketId);
        pos.size = uint128(size);
        pos.isLong = isLong;
        pos.entryTimestamp = uint64(block.timestamp);
        emit PositionOpened(msg.sender, marketId, size, isLong);
    }

    /// @inheritdoc IPerpEngine
    function closePosition(uint256 marketId) external {
        Position storage pos = positions[msg.sender][marketId];
        if (pos.size == 0) revert NoOpenPosition();
        uint256 closedSize = pos.size;
        delete positions[msg.sender][marketId];
        emit PositionClosed(msg.sender, marketId, closedSize);
    }

    /// @inheritdoc IPerpEngine
    function getPosition(address trader, uint256 marketId)
        external view returns (uint128 size, bool isLong, uint64 entryTimestamp)
    {
        Position memory p = positions[trader][marketId];
        return (p.size, p.isLong, p.entryTimestamp);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
