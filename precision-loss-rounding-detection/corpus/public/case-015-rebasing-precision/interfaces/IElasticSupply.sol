// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IElasticSupply {
    event Rebased(uint256 epoch, uint256 oldSupply, uint256 newSupply);
    event Transfer(address indexed from, address indexed to, uint256 value);

    function rebase(int256 supplyDelta) external;
    function balanceOf(address account) external view returns (uint256);
    function totalSupply() external view returns (uint256);
    function scaledTotalSupply() external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function sharesOf(address account) external view returns (uint256);
}
