import { BigInt } from "@graphprotocol/graph-ts";
import {
  PoolAdded,
  Staked,
  Withdrawn,
  RewardPaid,
  EmergencyWithdraw,
} from "../generated/MultiPoolStaking/MultiPoolStaking";
import { Pool, UserStake } from "../generated/schema";

export function handlePoolAdded(event: PoolAdded): void {
  const pool = new Pool(event.params.pid.toString());
  pool.stakingToken = event.params.stakingToken;
  pool.rewardToken = event.params.rewardToken;
  pool.rewardRate = event.params.rewardRate;
  pool.totalStaked = BigInt.zero();
  pool.totalRewardsPaid = BigInt.zero();
  pool.updatedAt = event.block.timestamp;
  pool.save();
}

export function handleStaked(event: Staked): void {
  const pid = event.params.pid.toString();
  const pool = Pool.load(pid);
  if (!pool) return;

  pool.totalStaked = pool.totalStaked.plus(event.params.amount);
  pool.updatedAt = event.block.timestamp;
  pool.save();

  const userId = ${pid}-;
  let stake = UserStake.load(userId);
  if (!stake) {
    stake = new UserStake(userId);
    stake.pool = pid;
    stake.user = event.params.user;
    stake.amount = BigInt.zero();
    stake.rewardsClaimed = BigInt.zero();
  }
  stake.amount = stake.amount.plus(event.params.amount);
  stake.save();
}

export function handleWithdrawn(event: Withdrawn): void {
  const pid = event.params.pid.toString();
  const pool = Pool.load(pid);
  if (pool) {
    pool.totalStaked = pool.totalStaked.minus(event.params.amount);
    pool.updatedAt = event.block.timestamp;
    pool.save();
  }
  const stake = UserStake.load(${pid}-);
  if (stake) {
    stake.amount = stake.amount.minus(event.params.amount);
    stake.save();
  }
}

export function handleRewardPaid(event: RewardPaid): void {
  const pid = event.params.pid.toString();
  const pool = Pool.load(pid);
  if (pool) {
    pool.totalRewardsPaid = pool.totalRewardsPaid.plus(event.params.reward);
    pool.save();
  }
  const stake = UserStake.load(${pid}-);
  if (stake) {
    stake.rewardsClaimed = stake.rewardsClaimed.plus(event.params.reward);
    stake.save();
  }
}

export function handleEmergencyWithdraw(event: EmergencyWithdraw): void {
  const pid = event.params.pid.toString();
  const pool = Pool.load(pid);
  if (pool) {
    pool.totalStaked = pool.totalStaked.minus(event.params.amount);
    pool.save();
  }
  const stake = UserStake.load(${pid}-);
  if (stake) {
    stake.amount = BigInt.zero();
    stake.save();
  }
}