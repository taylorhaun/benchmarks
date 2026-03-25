// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ILendingCore} from "./interfaces/ILendingCore.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
interface IUtilizationModel {
    function getBorrowRate(uint256 cash, uint256 borrows) external view returns (uint256);
}

/// @title LendingCore
/// @notice Lending pool with compound interest using a borrow index.
contract LendingCore is ILendingCore {
    IERC20 public immutable underlying;
    IUtilizationModel public rateModel;
    uint256 public totalDeposits;
    uint256 public totalBorrowsStored;
    uint256 public borrowIndex;
    uint256 public lastAccrualTimestamp;
    uint256 internal constant BASE = 1e18;
    uint256 internal constant YEAR = 365 days;
    mapping(address => uint256) public depositOf;
    mapping(address => uint256) internal _principal;
    mapping(address => uint256) internal _snap;
    error ZeroAmount();
    error InsufficientLiquidity();

    constructor(address _u, address _m) {
        underlying = IERC20(_u); rateModel = IUtilizationModel(_m);  borrowIndex = BASE; lastAccrualTimestamp = block.timestamp;
    }
    function totalBorrows() public view returns (uint256) { return totalBorrowsStored; }
    function accrueInterest() public {
        uint256 dt = block.timestamp - lastAccrualTimestamp;
        if (dt == 0) return;
        uint256 b = totalBorrowsStored;
        if (b == 0) { lastAccrualTimestamp = block.timestamp; return; }
        uint256 r = rateModel.getBorrowRate(underlying.balanceOf(address(this)), b);
        uint256 interest = b * r * dt / (BASE * YEAR);
        if (interest == 0 && b > 0) interest = 1;
        totalBorrowsStored = b + interest;
        uint256 d = borrowIndex * r * dt / (BASE * YEAR);
        borrowIndex += d > 0 ? d : 1;
        lastAccrualTimestamp = block.timestamp;
        emit InterestAccrued(borrowIndex, block.timestamp);
    }
    function supply(uint256 amt) external {
        if (amt == 0) revert ZeroAmount();
        accrueInterest();
        underlying.transferFrom(msg.sender, address(this), amt);
        depositOf[msg.sender] += amt; totalDeposits += amt;
        emit Supplied(msg.sender, amt);
    }
    function borrow(uint256 amt) external {
        if (amt == 0) revert ZeroAmount();
        accrueInterest();
        if (amt > underlying.balanceOf(address(this))) revert InsufficientLiquidity();
        _principal[msg.sender] += amt; _snap[msg.sender] = borrowIndex; totalBorrowsStored += amt;
        underlying.transfer(msg.sender, amt);  emit Borrowed(msg.sender, amt);
    }
    function repay(uint256 amt) external {
        if (amt == 0) revert ZeroAmount();
        accrueInterest();
        uint256 owed = borrowBalanceOf(msg.sender);
        uint256 actual = amt > owed ? owed : amt;
        underlying.transferFrom(msg.sender, address(this), actual);  totalBorrowsStored -= actual;
        _principal[msg.sender] = owed - actual; _snap[msg.sender] = borrowIndex; emit Repaid(msg.sender, actual);
    }
    function borrowBalanceOf(address u) public view returns (uint256) {
        return _principal[u] == 0 ? 0 : _principal[u] * borrowIndex / _snap[u];
    }
    function exchangeRate() external view returns (uint256) {
        if (totalDeposits == 0) return BASE;
        return (underlying.balanceOf(address(this)) + totalBorrowsStored) * BASE / totalDeposits;
    }
}
