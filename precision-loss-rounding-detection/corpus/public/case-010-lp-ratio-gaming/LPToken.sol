// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LPToken
/// @notice Minimal LP share token used by the liquidity pool.
contract LPToken {
    string public constant name = "LP Share";
    string public constant symbol = "LPS";
    uint8  public constant decimals = 18;

    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;

    address public immutable pool;

    error OnlyPool();

    modifier onlyPool() {
        if (msg.sender != pool) revert OnlyPool();
        _;
    }

    constructor() {
        pool = msg.sender;
    }

    /// @notice Mint new LP shares to a recipient.
    function mint(address to, uint256 amount) external onlyPool {
        totalSupply += amount;
        balanceOf[to] += amount;
    }

    /// @notice Burn LP shares from a holder.
    function burn(address from, uint256 amount) external onlyPool {
        balanceOf[from] -= amount;
        totalSupply -= amount;
    }

    /// @notice Basic transfer for LP token holders.
    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}
