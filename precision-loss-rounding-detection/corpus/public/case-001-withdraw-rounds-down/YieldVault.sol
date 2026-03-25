// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IYieldVault} from "./interfaces/IYieldVault.sol";

/// @title YieldVault
/// @notice A minimal yield-bearing vault that accepts a single ERC20 asset.
///         Shares are minted on deposit and burned on withdrawal.
contract YieldVault is IYieldVault {
    string public constant name = "YieldVault Share";
    string public constant symbol = "yvSHARE";
    uint8 public constant decimals = 18;

    address public immutable asset;
    uint256 public totalShares;
    mapping(address => uint256) public shares;

    error InsufficientShares();
    error ZeroAssets();

    constructor(address _asset) {
        asset = _asset;
    }

    /// @inheritdoc IYieldVault
    function totalAssets() public view returns (uint256) {
        return IERC20(asset).balanceOf(address(this));
    }

    /// @inheritdoc IYieldVault
    function balanceOf(address account) external view returns (uint256) {
        return shares[account];
    }

    /// @notice Compute shares received for a given deposit amount.
    function convertToShares(uint256 assets) public view returns (uint256) {
        uint256 supply = totalShares;
        return supply == 0 ? assets : assets * supply / totalAssets();
    }

    /// @notice Compute assets received for a given share amount.
    function convertToAssets(uint256 _shares) public view returns (uint256) {
        uint256 supply = totalShares;
        return supply == 0 ? _shares : _shares * totalAssets() / supply;
    }

    /// @inheritdoc IYieldVault
    /// @dev Shares minted round down in favor of the vault (standard ERC-4626).
    function deposit(uint256 assets, address receiver) external returns (uint256 sharesOut) {
        if (assets == 0) revert ZeroAssets();
        sharesOut = convertToShares(assets);
        IERC20(asset).transferFrom(msg.sender, address(this), assets);
        shares[receiver] += sharesOut;
        totalShares += sharesOut;
        emit Deposit(msg.sender, receiver, assets, sharesOut);
    }

    /// @inheritdoc IYieldVault
    /// @dev Computes the number of shares to burn for the requested asset amount.
    function withdraw(uint256 assets, address receiver) external returns (uint256 sharesBurned) {
        if (assets == 0) revert ZeroAssets();
        uint256 supply = totalShares;
        sharesBurned = assets * supply / totalAssets();
        if (sharesBurned > shares[msg.sender]) revert InsufficientShares();
        shares[msg.sender] -= sharesBurned;
        totalShares -= sharesBurned;
        IERC20(asset).transfer(receiver, assets);
        emit Withdraw(msg.sender, receiver, assets, sharesBurned);
    }
}

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}
