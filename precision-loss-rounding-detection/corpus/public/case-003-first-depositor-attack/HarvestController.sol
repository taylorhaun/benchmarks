// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IStrategyVault} from "./interfaces/IStrategyVault.sol";

/// @title HarvestController
/// @notice Harvests yield from an external strategy and pushes it into the vault.
contract HarvestController {
    address public keeper;
    address public vault;
    address public strategy;
    uint256 public lastHarvest;

    event Harvested(uint256 gain, uint256 timestamp);
    event KeeperUpdated(address indexed oldKeeper, address indexed newKeeper);

    error OnlyKeeper();
    error TooSoon();

    uint256 public constant MIN_DELAY = 1 hours;

    constructor(address _vault, address _strategy) {
        keeper = msg.sender;
        vault = _vault;
        strategy = _strategy;
    }

    /// @notice Trigger a harvest, collecting yield from the strategy into the vault.
    /// @dev The strategy simply transfers tokens to the vault, increasing totalAssets.
    function harvest() external {
        if (msg.sender != keeper) revert OnlyKeeper();
        if (block.timestamp < lastHarvest + MIN_DELAY) revert TooSoon();
        uint256 balBefore = IERC20(IStrategyVault(vault).totalAssets()).balanceOf(vault);
        IStrategy(strategy).collect(vault);
        uint256 balAfter = IERC20(IStrategyVault(vault).totalAssets()).balanceOf(vault);
        uint256 gain = balAfter > balBefore ? balAfter - balBefore : 0;
        lastHarvest = block.timestamp;
        emit Harvested(gain, block.timestamp);
    }

    /// @notice Update the keeper address.
    function setKeeper(address _keeper) external {
        if (msg.sender != keeper) revert OnlyKeeper();
        emit KeeperUpdated(keeper, _keeper);
        keeper = _keeper;
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
}

interface IStrategy {
    function collect(address recipient) external;
}
