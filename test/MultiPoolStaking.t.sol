// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {MultiPoolStaking} from "../src/MultiPoolStaking.sol";

contract MultiPoolStakingTest is Test {
    MultiPoolStaking staking;
    ERC20Mock stakeToken;
    ERC20Mock rewardToken;
    address alice = address(0xA11CE);

    function setUp() public {
        staking = new MultiPoolStaking(address(this));
        stakeToken = new ERC20Mock();
        rewardToken = new ERC20Mock();
        staking.addPool(stakeToken, rewardToken, 1e18);
        rewardToken.mint(address(staking), 1_000_000e18);
        stakeToken.mint(alice, 100e18);
    }

    function test_TimeWeightedReward() public {
        vm.startPrank(alice);
        stakeToken.approve(address(staking), 100e18);
        staking.stake(0, 100e18);
        vm.warp(block.timestamp + 10);
        assertEq(staking.earned(0, alice), 10e18);
        staking.claimReward(0);
        assertEq(rewardToken.balanceOf(alice), 10e18);
        vm.stopPrank();
    }
}