// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ICollateralManager {
    event PositionOpened(address indexed user, uint256 collateral, uint256 debt);
    event PositionLiquidated(address indexed user, address indexed liquidator, uint256 debtRepaid, uint256 bonus);
    event CollateralAdded(address indexed user, uint256 amount);

    function openPosition(uint256 collateralAmount, uint256 borrowAmount) external;
    function addCollateral(uint256 amount) external;
    function liquidate(address user) external;
    function getHealthFactor(address user) external view returns (uint256);
    function liquidationBonusBps() external view returns (uint256);
}
