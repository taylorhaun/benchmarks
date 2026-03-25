// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}

/// @title StrategyAdapter
/// @notice Reports yield from an external lending protocol back to the vault.
contract StrategyAdapter {
    address public immutable vault;
    IERC20 public immutable underlying;
    address public keeper;

    uint256 public deployedCapital;
    uint256 public accruedYield;

    event Harvested(uint256 profit, uint256 timestamp);
    event Deposited(uint256 amount);
    event Withdrawn(uint256 amount);

    error OnlyVault();
    error OnlyKeeper();

    modifier onlyVault() {
        if (msg.sender != vault) revert OnlyVault();
        _;
    }

    modifier onlyKeeper() {
        if (msg.sender != keeper) revert OnlyKeeper();
        _;
    }

    constructor(address _vault, address _underlying, address _keeper) {
        vault = _vault;
        underlying = IERC20(_underlying);
        keeper = _keeper;
    }

    /// @notice Total value held by this strategy, including unreported yield.
    function totalHoldings() external view returns (uint256) {
        return deployedCapital + accruedYield;
    }

    /// @notice Vault pushes capital here for deployment.
    function receiveDeposit(uint256 amount) external onlyVault {
        underlying.transferFrom(vault, address(this), amount);
        deployedCapital += amount;
        emit Deposited(amount);
    }

    /// @notice Vault requests capital back.
    function withdrawToVault(uint256 amount) external onlyVault {
        uint256 available = underlying.balanceOf(address(this));
        uint256 toSend = amount > available ? available : amount;
        deployedCapital -= toSend;
        underlying.transfer(vault, toSend);
        emit Withdrawn(toSend);
    }

    /// @notice Keeper reports yield; transfers profit back to vault.
    function harvest(uint256 profit) external onlyKeeper {
        accruedYield = 0;
        if (profit > 0) {
            underlying.transfer(vault, profit);
        }
        emit Harvested(profit, block.timestamp);
    }

    /// @notice Simulate yield accrual (would be replaced by actual lending protocol).
    function simulateYield(uint256 amount) external onlyKeeper {
        accruedYield += amount;
    }
}
