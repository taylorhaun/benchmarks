// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "./interfaces/IYieldVault.sol";
import {IYieldVault} from "./interfaces/IYieldVault.sol";

/// @title FeeAccumulator
/// @notice Collects protocol fees from external sources and compounds them into the vault.
contract FeeAccumulator {
    address public owner;
    address public vault;
    address public asset;

    event FeesCompounded(uint256 amount);
    event OwnershipTransferred(address indexed prev, address indexed next);

    error Unauthorized();
    error ZeroAmount();

    modifier onlyOwner() {
        if (msg.sender != owner) revert Unauthorized();
        _;
    }

    constructor(address _vault, address _asset) {
        owner = msg.sender;
        vault = _vault;
        asset = _asset;
    }

    /// @notice Push collected fees into the vault, increasing totalAssets for all shareholders.
    function compound() external onlyOwner {
        uint256 bal = IERC20(asset).balanceOf(address(this));
        if (bal == 0) revert ZeroAmount();
        IERC20(asset).transfer(vault, bal);
        emit FeesCompounded(bal);
    }

    /// @notice Transfer ownership of the accumulator.
    function transferOwnership(address newOwner) external onlyOwner {
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    /// @notice View pending fees available for compounding.
    function pendingFees() external view returns (uint256) {
        return IERC20(asset).balanceOf(address(this));
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
    function approve(address, uint256) external returns (bool);
}
