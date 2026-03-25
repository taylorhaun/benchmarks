// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/IElasticSupply.sol";

/// @title ElasticSupply
/// @notice Rebasing ERC20 token. Balances are derived from internal share counts
///         and a global supply scalar. When supply expands or contracts, all
///         holder balances adjust proportionally via the shares-to-balance ratio.
contract ElasticSupply is IElasticSupply {
    string public constant name = "Elastic Token";
    string public constant symbol = "ELST";
    uint8  public constant decimals = 18;

    uint256 private constant SHARES_PRECISION = 1e24;

    uint256 private _totalShares;
    uint256 private _totalSupply;
    mapping(address => uint256) private _shares;

    address public controller;

    error OnlyController();
    error ZeroAddress();

    modifier onlyController() {
        if (msg.sender != controller) revert OnlyController();
        _;
    }

    constructor(uint256 initialSupply) {
        controller = msg.sender;
        _totalSupply = initialSupply;
        _totalShares = initialSupply * SHARES_PRECISION;
        _shares[msg.sender] = _totalShares;
    }

    function setController(address _controller) external onlyController {
        controller = _controller;
    }

    /// @inheritdoc IElasticSupply
    function rebase(int256 supplyDelta) external override onlyController {
        uint256 oldSupply = _totalSupply;
        if (supplyDelta < 0) {
            _totalSupply -= uint256(-supplyDelta);
        } else {
            _totalSupply += uint256(supplyDelta);
        }
        if (_totalSupply < 1) _totalSupply = 1;
        emit Rebased(0, oldSupply, _totalSupply);
    }

    /// @inheritdoc IElasticSupply
    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    /// @inheritdoc IElasticSupply
    function scaledTotalSupply() external view override returns (uint256) {
        return _totalShares;
    }

    /// @inheritdoc IElasticSupply
    function sharesOf(address account) external view override returns (uint256) {
        return _shares[account];
    }

    /// @inheritdoc IElasticSupply
    function balanceOf(address account) public view override returns (uint256) {
        return _shares[account] * _totalSupply / _totalShares;
    }

    /// @inheritdoc IElasticSupply
    function transfer(address to, uint256 amount) external override returns (bool) {
        if (to == address(0)) revert ZeroAddress();
        uint256 sharesToTransfer = amount * _totalShares / _totalSupply;
        _shares[msg.sender] -= sharesToTransfer;
        _shares[to] += sharesToTransfer;
        emit Transfer(msg.sender, to, amount);
        return true;
    }
}
