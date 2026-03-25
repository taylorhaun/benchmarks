// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITokenVault} from "./interfaces/ITokenVault.sol";

/// @title DepositRouter
/// @notice Aggregates deposits from multiple callers and routes them into a TokenVault.
///         Useful for protocols that batch small deposits to save gas.
contract DepositRouter {
    ITokenVault public immutable vault;
    IERC20 public immutable token;

    mapping(address => uint256) public pending;
    address[] internal _depositors;

    event Queued(address indexed user, uint256 amount);
    event BatchFlushed(uint256 totalAssets, uint256 totalShares);

    error NothingQueued();
    error ZeroAmount();

    constructor(address _vault, address _token) {
        vault = ITokenVault(_vault);
        token = IERC20(_token);
        IERC20(_token).approve(_vault, type(uint256).max);
    }

    /// @notice Queue a deposit to be batched on the next flush.
    function queue(uint256 amount) external {
        if (amount == 0) revert ZeroAmount();
        token.transferFrom(msg.sender, address(this), amount);
        if (pending[msg.sender] == 0) {
            _depositors.push(msg.sender);
        }
        pending[msg.sender] += amount;
        emit Queued(msg.sender, amount);
    }

    /// @notice Flush all queued deposits into the vault.
    function flush() external {
        uint256 total = token.balanceOf(address(this));
        if (total == 0) revert NothingQueued();
        uint256 sharesBefore = vault.shareBalance(address(this));
        vault.deposit(total);
        uint256 sharesReceived = vault.shareBalance(address(this)) - sharesBefore;
        emit BatchFlushed(total, sharesReceived);
        // proportional share distribution is handled off-chain
        for (uint256 i = 0; i < _depositors.length; i++) {
            delete pending[_depositors[i]];
        }
        delete _depositors;
    }

    /// @notice View the total queued amount waiting for flush.
    function pendingTotal() external view returns (uint256) {
        return token.balanceOf(address(this));
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
    function approve(address, uint256) external returns (bool);
}
