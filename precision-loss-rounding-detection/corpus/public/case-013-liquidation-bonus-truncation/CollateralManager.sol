// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/ICollateralManager.sol";
import "./PriceFeed.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title CollateralManager
/// @notice Manages collateralized debt positions with liquidation support.
///         Liquidators receive a bonus percentage on the debt they repay.
contract CollateralManager is ICollateralManager {
    IERC20Minimal public immutable collateralToken;
    IERC20Minimal public immutable debtToken;
    PriceFeed public immutable oracle;

    uint256 public override liquidationBonusBps;
    uint256 public constant LIQUIDATION_THRESHOLD = 15000; // 150% in bps
    uint256 public constant BPS_DENOM = 10000;

    struct Position {
        uint256 collateral;
        uint256 debt;
    }
    mapping(address => Position) public positions;

    error PositionHealthy();
    error InsufficientCollateral();
    error ZeroAmount();

    constructor(
        address _collateral,
        address _debt,
        address _oracle,
        uint256 _liquidationBonusBps
    ) {
        collateralToken = IERC20Minimal(_collateral);
        debtToken = IERC20Minimal(_debt);
        oracle = PriceFeed(_oracle);
        liquidationBonusBps = _liquidationBonusBps;
    }

    /// @inheritdoc ICollateralManager
    function openPosition(uint256 collateralAmount, uint256 borrowAmount) external override {
        if (collateralAmount == 0) revert ZeroAmount();
        collateralToken.transferFrom(msg.sender, address(this), collateralAmount);
        positions[msg.sender].collateral += collateralAmount;
        positions[msg.sender].debt += borrowAmount;

        if (getHealthFactor(msg.sender) < BPS_DENOM) revert InsufficientCollateral();
        debtToken.transfer(msg.sender, borrowAmount);
        emit PositionOpened(msg.sender, collateralAmount, borrowAmount);
    }

    /// @inheritdoc ICollateralManager
    function addCollateral(uint256 amount) external override {
        collateralToken.transferFrom(msg.sender, address(this), amount);
        positions[msg.sender].collateral += amount;
        emit CollateralAdded(msg.sender, amount);
    }

    /// @inheritdoc ICollateralManager
    function liquidate(address user) external override {
        if (getHealthFactor(user) >= BPS_DENOM) revert PositionHealthy();

        Position storage pos = positions[user];
        uint256 debtAmount = pos.debt;
        uint256 bonus = debtAmount * liquidationBonusBps / BPS_DENOM;

        uint256 collateralValue = oracle.valueOf(address(collateralToken), pos.collateral);
        uint256 debtValue = oracle.valueOf(address(debtToken), debtAmount);
        uint256 seizeCollateral = (debtValue + bonus) * pos.collateral / collateralValue;

        if (seizeCollateral > pos.collateral) seizeCollateral = pos.collateral;

        debtToken.transferFrom(msg.sender, address(this), debtAmount);
        collateralToken.transfer(msg.sender, seizeCollateral);

        pos.debt = 0;
        pos.collateral -= seizeCollateral;

        emit PositionLiquidated(user, msg.sender, debtAmount, bonus);
    }

    /// @inheritdoc ICollateralManager
    function getHealthFactor(address user) public view override returns (uint256) {
        Position storage pos = positions[user];
        if (pos.debt == 0) return type(uint256).max;
        uint256 colVal = oracle.valueOf(address(collateralToken), pos.collateral);
        uint256 debtVal = oracle.valueOf(address(debtToken), pos.debt);
        return colVal * BPS_DENOM / (debtVal * LIQUIDATION_THRESHOLD / BPS_DENOM);
    }
}
