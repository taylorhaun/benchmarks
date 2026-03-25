// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title MarginManager
/// @notice Manages margin requirements for leveraged positions. Checks that
///         traders have sufficient collateral before opening positions.
contract MarginManager {
    address public engine;
    address public admin;

    uint256 public maintenanceMarginBps = 500;  // 5%
    uint256 public initialMarginBps = 1000;     // 10%

    mapping(uint256 => uint256) public indexPrice; // marketId -> price in 1e18

    event PriceUpdated(uint256 indexed marketId, uint256 price);
    event MarginParamsUpdated(uint256 maintenance, uint256 initial);

    error OnlyAdmin();
    error OnlyEngine();
    error InsufficientMargin();

    constructor(address _engine) {
        engine = _engine;
        admin = msg.sender;
    }

    /// @notice Update the index price for a market.
    function setIndexPrice(uint256 marketId, uint256 price) external {
        if (msg.sender != admin) revert OnlyAdmin();
        indexPrice[marketId] = price;
        emit PriceUpdated(marketId, price);
    }

    /// @notice Update margin ratio parameters.
    function setMarginParams(uint256 _maintenance, uint256 _initial) external {
        if (msg.sender != admin) revert OnlyAdmin();
        maintenanceMarginBps = _maintenance;
        initialMarginBps = _initial;
        emit MarginParamsUpdated(_maintenance, _initial);
    }

    /// @notice Check whether a trader meets the initial margin requirement for a position.
    /// @param margin     Trader's total margin balance
    /// @param size       Position size in base units
    /// @param marketId   The market being traded
    function checkInitialMargin(uint256 margin, uint256 size, uint256 marketId) external view {
        uint256 notional = size * indexPrice[marketId] / 1e18;
        uint256 required = notional * initialMarginBps / 10000;
        if (margin < required) revert InsufficientMargin();
    }

    /// @notice Check whether a trader meets the maintenance margin requirement.
    function checkMaintenanceMargin(uint256 margin, uint256 size, uint256 marketId) external view {
        uint256 notional = size * indexPrice[marketId] / 1e18;
        uint256 required = notional * maintenanceMarginBps / 10000;
        if (margin < required) revert InsufficientMargin();
    }

    /// @notice Compute the notional value of a position.
    function notionalValue(uint256 size, uint256 marketId) external view returns (uint256) {
        return size * indexPrice[marketId] / 1e18;
    }
}
