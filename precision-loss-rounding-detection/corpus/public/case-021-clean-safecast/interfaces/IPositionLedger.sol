// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IPositionLedger {
    struct PositionView {
        uint256 collateral;
        uint256 debt;
        uint256 lastUpdate;
    }

    event PositionOpened(address indexed user, uint256 collateral, uint256 debt);
    event PositionClosed(address indexed user);
    event CollateralAdded(address indexed user, uint256 amount);
    event DebtRepaid(address indexed user, uint256 amount);

    function openPosition(uint256 collateral, uint256 debt) external;
    function addCollateral(uint256 amount) external;
    function repayDebt(uint256 amount) external;
    function closePosition() external;
    function getPosition(address user) external view returns (PositionView memory);
    function isHealthy(address user) external view returns (bool);
}
