// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";

contract MultiPoolStaking is AccessControl, ReentrancyGuard, Pausable {
    using SafeERC20 for IERC20;

    bytes32 public constant POOL_MANAGER_ROLE = keccak256("POOL_MANAGER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    uint256 private constant PRECISION = 1e18;

    struct PoolInfo {
        IERC20 stakingToken;
        IERC20 rewardToken;
        uint256 rewardRate;
        uint256 lastUpdateTime;
        uint256 rewardPerTokenStored;
        uint256 totalStaked;
        bool active;
    }

    struct UserInfo {
        uint256 amount;
        uint256 userRewardPerTokenPaid;
        uint256 rewards;
    }

    PoolInfo[] public pools;
    mapping(uint256 => mapping(address => UserInfo)) public userInfo;

    event PoolAdded(uint256 indexed pid, address indexed stakingToken, address indexed rewardToken, uint256 rewardRate);
    event RewardRateUpdated(uint256 indexed pid, uint256 newRate);
    event Staked(uint256 indexed pid, address indexed user, uint256 amount);
    event Withdrawn(uint256 indexed pid, address indexed user, uint256 amount);
    event RewardPaid(uint256 indexed pid, address indexed user, uint256 reward);
    event EmergencyWithdraw(uint256 indexed pid, address indexed user, uint256 amount);

    constructor(address admin) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(POOL_MANAGER_ROLE, admin);
        _grantRole(PAUSER_ROLE, admin);
    }

    function poolLength() external view returns (uint256) {
        return pools.length;
    }

    function addPool(IERC20 _stakingToken, IERC20 _rewardToken, uint256 _rewardRate) external onlyRole(POOL_MANAGER_ROLE) {
        pools.push(PoolInfo({
            stakingToken: _stakingToken,
            rewardToken: _rewardToken,
            rewardRate: _rewardRate,
            lastUpdateTime: block.timestamp,
            rewardPerTokenStored: 0,
            totalStaked: 0,
            active: true
        }));
        emit PoolAdded(pools.length - 1, address(_stakingToken), address(_rewardToken), _rewardRate);
    }

    function setRewardRate(uint256 _pid, uint256 _newRate) external onlyRole(POOL_MANAGER_ROLE) {
        _updateReward(_pid, address(0));
        pools[_pid].rewardRate = _newRate;
        emit RewardRateUpdated(_pid, _newRate);
    }

    function rewardPerToken(uint256 _pid) public view returns (uint256) {
        PoolInfo storage pool = pools[_pid];
        if (pool.totalStaked == 0) return pool.rewardPerTokenStored;

        uint256 timeElapsed = block.timestamp - pool.lastUpdateTime;
        return pool.rewardPerTokenStored + ((timeElapsed * pool.rewardRate * PRECISION) / pool.totalStaked);
    }

    function earned(uint256 _pid, address _account) public view returns (uint256) {
        UserInfo storage user = userInfo[_pid][_account];
        return ((user.amount * (rewardPerToken(_pid) - user.userRewardPerTokenPaid)) / PRECISION) + user.rewards;
    }

    function _updateReward(uint256 _pid, address _account) internal {
        PoolInfo storage pool = pools[_pid];
        pool.rewardPerTokenStored = rewardPerToken(_pid);
        pool.lastUpdateTime = block.timestamp;

        if (_account != address(0)) {
            UserInfo storage user = userInfo[_pid][_account];
            user.rewards = earned(_pid, _account);
            user.userRewardPerTokenPaid = pool.rewardPerTokenStored;
        }
    }

    function stake(uint256 _pid, uint256 _amount) external nonReentrant whenNotPaused {
        require(_amount > 0, "Amount must be > 0");
        PoolInfo storage pool = pools[_pid];
        require(pool.active, "Pool inactive");

        _updateReward(_pid, msg.sender);
        pool.totalStaked += _amount;
        userInfo[_pid][msg.sender].amount += _amount;

        pool.stakingToken.safeTransferFrom(msg.sender, address(this), _amount);
        emit Staked(_pid, msg.sender, _amount);
    }

    function withdraw(uint256 _pid, uint256 _amount) external nonReentrant {
        UserInfo storage user = userInfo[_pid][msg.sender];
        require(_amount > 0 && user.amount >= _amount, "Invalid amount");

        _updateReward(_pid, msg.sender);
        pools[_pid].totalStaked -= _amount;
        user.amount -= _amount;

        pools[_pid].stakingToken.safeTransfer(msg.sender, _amount);
        emit Withdrawn(_pid, msg.sender, _amount);
    }

    function claimReward(uint256 _pid) external nonReentrant {
        _updateReward(_pid, msg.sender);
        UserInfo storage user = userInfo[_pid][msg.sender];
        uint256 reward = user.rewards;
        if (reward > 0) {
            user.rewards = 0;
            pools[_pid].rewardToken.safeTransfer(msg.sender, reward);
            emit RewardPaid(_pid, msg.sender, reward);
        }
    }

    function emergencyWithdraw(uint256 _pid) external nonReentrant {
        UserInfo storage user = userInfo[_pid][msg.sender];
        uint256 amount = user.amount;
        require(amount > 0, "Nothing to withdraw");

        user.amount = 0;
        user.rewards = 0;
        user.userRewardPerTokenPaid = pools[_pid].rewardPerTokenStored;
        pools[_pid].totalStaked -= amount;

        pools[_pid].stakingToken.safeTransfer(msg.sender, amount);
        emit EmergencyWithdraw(_pid, msg.sender, amount);
    }

    function pause() external onlyRole(PAUSER_ROLE) { _pause(); }
    function unpause() external onlyRole(PAUSER_ROLE) { _unpause(); }
}