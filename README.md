# DeFi Yield Staking Protocol

Multi-pool ERC-20 staking protocol built with **Foundry** and **OpenZeppelin**, paired with a **The Graph** subgraph for indexing pool TVL, reward rates, and user positions.

## Overview

- **Multi-pool staking:** Supports staking ERC-20 tokens across configurable pools with time-weighted reward distribution and `O(1)` reward-per-token accounting.
- **Access & safety:** Uses `AccessControl` roles (`POOL_MANAGER_ROLE`, `PAUSER_ROLE`), `ReentrancyGuard`, `Pausable`, and an `emergencyWithdraw` path that forfeits pending rewards to recover principal.
- **Indexing:** Subgraph schema and event handlers (`PoolAdded`, `Staked`, `Withdrawn`, `RewardPaid`, `EmergencyWithdraw`) track pool balances, total staked amounts, and user claim history for APY and TVL views.

## Structure

- `src/MultiPoolStaking.sol` — Core staking contract.
- `script/Deploy.s.sol` — Foundry script initializing the contract with an admin address.
- `test/MultiPoolStaking.t.sol` — Unit test covering reward accrual and claiming.
- `subgraph/` — GraphQL schema and event mapping logic.