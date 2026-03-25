// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ISharePriceVault} from "./interfaces/ISharePriceVault.sol";

/// @title PriceOracle
/// @notice Reads share prices from registered vaults and exposes them as
///         collateral valuations for lending protocols.
contract PriceOracle {
    address public admin;

    mapping(address => address) public vaultForToken;  // share token -> vault
    mapping(address => uint256) public floorPrice;     // minimum accepted price

    event VaultRegistered(address indexed shareToken, address indexed vault);
    event FloorPriceSet(address indexed shareToken, uint256 floor);

    error OnlyAdmin();
    error VaultNotRegistered();
    error PriceBelowFloor();

    constructor() {
        admin = msg.sender;
    }

    /// @notice Register a vault as the price source for its share token.
    function registerVault(address shareToken, address vault) external {
        if (msg.sender != admin) revert OnlyAdmin();
        vaultForToken[shareToken] = vault;
        emit VaultRegistered(shareToken, vault);
    }

    /// @notice Set a floor price below which the oracle reverts. Prevents
    ///         stale or manipulated prices from being consumed downstream.
    function setFloorPrice(address shareToken, uint256 floor) external {
        if (msg.sender != admin) revert OnlyAdmin();
        floorPrice[shareToken] = floor;
        emit FloorPriceSet(shareToken, floor);
    }

    /// @notice Get the current price of one share token in underlying terms.
    function getPrice(address shareToken) external view returns (uint256) {
        address vault = vaultForToken[shareToken];
        if (vault == address(0)) revert VaultNotRegistered();
        uint256 price = ISharePriceVault(vault).getSharePrice();
        if (price < floorPrice[shareToken]) revert PriceBelowFloor();
        return price;
    }

    /// @notice Value a position of share tokens in underlying terms.
    function valuePosition(address shareToken, uint256 amount) external view returns (uint256) {
        address vault = vaultForToken[shareToken];
        if (vault == address(0)) revert VaultNotRegistered();
        uint256 price = ISharePriceVault(vault).getSharePrice();
        return amount * price;
    }
}
