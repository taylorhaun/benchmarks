// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
}

/// @title ProtocolFees
/// @notice Collects and distributes accumulated swap fees to treasury and stakers.
contract ProtocolFees {
    address public admin;
    address public treasury;
    uint256 public treasuryBps;
    uint256 public constant MAX_BPS = 10000;

    mapping(address => uint256) public claimable;
    address[] public stakers;
    mapping(address => uint256) public weight;
    uint256 public totalWeight;

    event FeesDistributed(uint256 toTreasury, uint256 toStakers);
    event StakerAdded(address indexed staker, uint256 weight);

    error Unauthorized();
    error InvalidBps();

    modifier onlyAdmin() { if (msg.sender != admin) revert Unauthorized(); _; }

    constructor(address _treasury, uint256 _treasuryBps) {
        admin = msg.sender; treasury = _treasury; treasuryBps = _treasuryBps;
    }

    function setTreasuryBps(uint256 _bps) external onlyAdmin {
        if (_bps > MAX_BPS) revert InvalidBps();
        treasuryBps = _bps;
    }

    function addStaker(address staker, uint256 w) external onlyAdmin {
        if (weight[staker] == 0) stakers.push(staker);
        totalWeight += w - weight[staker];
        weight[staker] = w;
        emit StakerAdded(staker, w);
    }

    /// @notice Split a token's collected fees between treasury and stakers.
    ///         Treasury share uses ceiling division to prevent fee leakage.
    function distribute(address token) external {
        uint256 bal = IERC20(token).balanceOf(address(this));
        if (bal == 0) return;
        uint256 toTreasury = (bal * treasuryBps + (MAX_BPS - 1)) / MAX_BPS;
        if (toTreasury > bal) toTreasury = bal;
        uint256 toStakers = bal - toTreasury;
        if (toTreasury > 0) IERC20(token).transfer(treasury, toTreasury);
        if (toStakers > 0 && totalWeight > 0) {
            for (uint256 i = 0; i < stakers.length; i++) {
                claimable[stakers[i]] += toStakers * weight[stakers[i]] / totalWeight;
            }
        }
        emit FeesDistributed(toTreasury, toStakers);
    }

    function claim(address token) external {
        uint256 amt = claimable[msg.sender];
        if (amt > 0) { claimable[msg.sender] = 0; IERC20(token).transfer(msg.sender, amt); }
    }
}
