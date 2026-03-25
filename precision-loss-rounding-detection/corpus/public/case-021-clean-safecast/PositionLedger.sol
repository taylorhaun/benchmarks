// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IPositionLedger} from "./interfaces/IPositionLedger.sol";

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IRiskEngine { function maxDebtForCollateral(uint256) external view returns (uint256); }

/// @title PositionLedger
/// @notice Manages leveraged positions using packed uint128 storage for gas efficiency.
contract PositionLedger is IPositionLedger {
    struct PackedPosition { uint128 collateral; uint128 debt; }
    IERC20 public immutable collateralToken;
    IERC20 public immutable debtToken;
    IRiskEngine public riskEngine;
    mapping(address => PackedPosition) internal _pos;
    mapping(address => uint64) public lastUpdateBlock;

    error PositionExists();
    error NoPosition();
    error ExceedsUint128();
    error Unhealthy();
    constructor(address _col, address _debt, address _risk) {
        collateralToken = IERC20(_col); debtToken = IERC20(_debt); riskEngine = IRiskEngine(_risk);
    }
    function _toU128(uint256 v) internal pure returns (uint128) {
        if (v > type(uint128).max) revert ExceedsUint128();
        return uint128(v);
    }
    function openPosition(uint256 collateral, uint256 debt) external {
        PackedPosition storage p = _pos[msg.sender];
        if (p.collateral != 0 || p.debt != 0) revert PositionExists();
        if (debt > riskEngine.maxDebtForCollateral(collateral)) revert Unhealthy();
        collateralToken.transferFrom(msg.sender, address(this), collateral);
        debtToken.transfer(msg.sender, debt);
        p.collateral = _toU128(collateral); p.debt = _toU128(debt);
        lastUpdateBlock[msg.sender] = uint64(block.number);
        emit PositionOpened(msg.sender, collateral, debt);
    }
    function addCollateral(uint256 amount) external {
        PackedPosition storage p = _pos[msg.sender];
        if (p.collateral == 0 && p.debt == 0) revert NoPosition();
        collateralToken.transferFrom(msg.sender, address(this), amount);
        p.collateral = _toU128(uint256(p.collateral) + amount);
        lastUpdateBlock[msg.sender] = uint64(block.number);
        emit CollateralAdded(msg.sender, amount);
    }
    function repayDebt(uint256 amount) external {
        PackedPosition storage p = _pos[msg.sender];
        if (p.collateral == 0 && p.debt == 0) revert NoPosition();
        uint256 cur = uint256(p.debt);
        uint256 repay = amount > cur ? cur : amount;
        debtToken.transferFrom(msg.sender, address(this), repay);
        p.debt = _toU128(cur - repay);
        lastUpdateBlock[msg.sender] = uint64(block.number);
        emit DebtRepaid(msg.sender, repay);
    }

    function closePosition() external {
        PackedPosition storage p = _pos[msg.sender];
        if (p.collateral == 0 && p.debt == 0) revert NoPosition();
        if (p.debt != 0) revert Unhealthy();
        uint256 col = uint256(p.collateral); p.collateral = 0;
        collateralToken.transfer(msg.sender, col);
        emit PositionClosed(msg.sender);
    }

    function getPosition(address user) external view returns (PositionView memory) {
        PackedPosition storage p = _pos[user];
        return PositionView(uint256(p.collateral), uint256(p.debt), uint256(lastUpdateBlock[user]));
    }

    function isHealthy(address user) external view returns (bool) {
        PackedPosition storage p = _pos[user];
        return uint256(p.debt) <= riskEngine.maxDebtForCollateral(uint256(p.collateral));
    }
}
