// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/ITaxableToken.sol";

/// @title TaxableToken
/// @notice ERC20 token with a basis-point transfer fee. A portion of every
///         transfer is routed to the fee recipient (typically a distributor).
contract TaxableToken is ITaxableToken {
    string public constant name = "Taxable Token";
    string public constant symbol = "TAXD";
    uint8  public constant decimals = 18;

    uint256 public override totalSupply;
    uint256 public override feeBps;
    address public override feeRecipient;
    address public owner;

    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowances;
    mapping(address => bool) public feeExempt;

    error ZeroAddress();

    constructor(uint256 initialSupply, uint256 _feeBps, address _feeRecipient) {
        owner = msg.sender;
        totalSupply = initialSupply;
        _balances[msg.sender] = initialSupply;
        feeBps = _feeBps;
        feeRecipient = _feeRecipient;
        feeExempt[msg.sender] = true;
    }

    function balanceOf(address account) external view override returns (uint256) {
        return _balances[account];
    }

    function approve(address spender, uint256 amount) external override returns (bool) {
        _allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external override returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external override returns (bool) {
        _allowances[from][msg.sender] -= amount;
        _transfer(from, to, amount);
        return true;
    }

    function _transfer(address from, address to, uint256 amount) internal {
        if (to == address(0)) revert ZeroAddress();

        uint256 fee = 0;
        if (!feeExempt[from] && !feeExempt[to]) {
            fee = amount * feeBps / 10000;
        }

        _balances[from] -= amount;
        _balances[to] += (amount - fee);

        if (fee > 0) {
            _balances[feeRecipient] += fee;
            emit FeeCollected(from, fee);
        }

        emit Transfer(from, to, amount - fee);
    }

    /// @notice Mark an address as exempt from transfer fees.
    function setFeeExempt(address account, bool exempt) external {
        require(msg.sender == owner);
        feeExempt[account] = exempt;
    }
}
