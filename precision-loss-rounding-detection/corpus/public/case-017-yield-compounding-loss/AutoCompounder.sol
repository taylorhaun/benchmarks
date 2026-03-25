// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./interfaces/IAutoCompounder.sol";
import "./YieldSource.sol";

interface IERC20Minimal {
    function transferFrom(address, address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @title AutoCompounder
/// @notice Vault that compounds yield from an external source across discrete
///         periods. Users deposit and the vault periodically applies the yield
///         rate to grow their balances.
contract AutoCompounder is IAutoCompounder {
    IERC20Minimal public immutable asset;
    YieldSource public immutable yieldSource;

    uint256 public override totalAssets;

    struct UserDeposit {
        uint256 principal;
        uint256 shares;
    }
    mapping(address => UserDeposit) public deposits;
    uint256 public totalShares;

    error ZeroAmount();
    error NoDeposit();
    error NothingToCompound();

    constructor(address _asset, uint256 _ratePerPeriod, uint256 _periodLength) {
        asset = IERC20Minimal(_asset);
        yieldSource = new YieldSource(_ratePerPeriod, _periodLength);
    }

    /// @inheritdoc IAutoCompounder
    function deposit(uint256 amount) external override {
        if (amount == 0) revert ZeroAmount();
        compound(0); // auto-compound before state change
        asset.transferFrom(msg.sender, address(this), amount);

        uint256 shares;
        if (totalShares == 0) {
            shares = amount;
        } else {
            shares = amount * totalShares / totalAssets;
        }

        deposits[msg.sender].principal += amount;
        deposits[msg.sender].shares += shares;
        totalShares += shares;
        totalAssets += amount;
        emit Deposited(msg.sender, amount);
    }

    /// @inheritdoc IAutoCompounder
    function withdraw() external override returns (uint256 principal, uint256 yieldAmount) {
        UserDeposit storage dep = deposits[msg.sender];
        if (dep.shares == 0) revert NoDeposit();
        compound(0);

        uint256 payout = dep.shares * totalAssets / totalShares;
        principal = dep.principal;
        yieldAmount = payout > principal ? payout - principal : 0;

        totalAssets -= payout;
        totalShares -= dep.shares;
        dep.shares = 0;
        dep.principal = 0;

        asset.transfer(msg.sender, payout);
        emit Withdrawn(msg.sender, payout, yieldAmount);
    }

    /// @inheritdoc IAutoCompounder
    function compound(uint256 extraPeriods) public override {
        uint256 elapsed = yieldSource.elapsedPeriods() + extraPeriods;
        if (elapsed == 0 || totalAssets == 0) return;

        uint256 rate = yieldSource.getRate();
        uint256 balance = totalAssets;

        for (uint256 i = 0; i < elapsed; i++) {
            uint256 yield_ = balance * rate / 1e18;
            balance += yield_;
        }

        totalAssets = balance;
        yieldSource.checkpoint(elapsed);
        emit Compounded(elapsed, balance);
    }

    /// @inheritdoc IAutoCompounder
    function balanceOf(address user) external view override returns (uint256) {
        if (totalShares == 0) return 0;
        return deposits[user].shares * totalAssets / totalShares;
    }
}
