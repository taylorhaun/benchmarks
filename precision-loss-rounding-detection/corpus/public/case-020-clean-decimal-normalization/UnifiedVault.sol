// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IUnifiedVault} from "./interfaces/IUnifiedVault.sol";

interface IERC20 {
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}

interface IDecimalRegistry {
    function getScaleFactor(address token) external view returns (uint256);
    function getDecimals(address token) external view returns (uint8);
}

/// @title UnifiedVault
/// @notice Multi-token vault that normalizes everything to 18-decimal precision
///         before computing shares, regardless of underlying token decimals.
contract UnifiedVault is IUnifiedVault {
    IDecimalRegistry public immutable registry;
    uint256 public totalShares;
    mapping(address => uint256) public shareBalanceOf;
    mapping(address => uint256) internal _normalizedHoldings;
    address[] internal _tokens;
    mapping(address => bool) internal _supported;

    error UnsupportedToken();
    error ZeroAmount();
    error InsufficientShares();

    constructor(address _registry) { registry = IDecimalRegistry(_registry); }

    function addToken(address token) external {
        if (_supported[token]) return;
        require(registry.getDecimals(token) <= 18, "decimals > 18");
        _tokens.push(token);
        _supported[token] = true;
        emit TokenAdded(token, registry.getDecimals(token));
    }

    function totalNormalizedAssets() public view returns (uint256 total) {
        for (uint256 i = 0; i < _tokens.length; i++) total += _normalizedHoldings[_tokens[i]];
    }

    function _normalize(address t, uint256 raw) internal view returns (uint256) {
        return raw * registry.getScaleFactor(t);
    }

    function _denormalize(address t, uint256 norm) internal view returns (uint256) {
        return norm / registry.getScaleFactor(t);
    }

    function deposit(address token, uint256 amount) external returns (uint256 shares) {
        if (!_supported[token]) revert UnsupportedToken();
        if (amount == 0) revert ZeroAmount();
        uint256 normIn = _normalize(token, amount);
        uint256 supply = totalShares;
        uint256 totalNorm = totalNormalizedAssets();
        shares = (supply == 0 || totalNorm == 0) ? normIn : normIn * supply / totalNorm;
        IERC20(token).transferFrom(msg.sender, address(this), amount);
        _normalizedHoldings[token] += normIn;
        totalShares += shares;
        shareBalanceOf[msg.sender] += shares;
        emit Deposit(msg.sender, token, amount, shares);
    }

    function withdraw(address token, uint256 shares) external returns (uint256 amount) {
        if (!_supported[token]) revert UnsupportedToken();
        if (shares == 0) revert ZeroAmount();
        if (shares > shareBalanceOf[msg.sender]) revert InsufficientShares();
        uint256 normOut = shares * totalNormalizedAssets() / totalShares;
        amount = _denormalize(token, normOut);
        shareBalanceOf[msg.sender] -= shares;
        totalShares -= shares;
        _normalizedHoldings[token] -= normOut;
        IERC20(token).transfer(msg.sender, amount);
        emit Withdraw(msg.sender, token, shares, amount);
    }
}
