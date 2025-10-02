# RewardsManager Test Documentation

## Overview
This document describes the unit tests implemented for the RewardsManager contract in Phase 4 of the fuzzing setup workflow. All 13 RewardsManager functions from testing_priority.md have been tested and verified.

## Test Summary

All 14 tests pass successfully (13 RewardsManager function tests + 1 placeholder test):
- Total tests: 14
- Passed: 14
- Failed: 0

## Test Descriptions

### 1. test_rewardsManager_notifyTransfer
**Priority:** 1
**Prerequisites:** None
**Description:** Tests the notifyTransfer function which handles balance changes (deposits, withdrawals, transfers).
**Setup:** Uses address(0) as 'from' parameter to simulate a deposit.
**Key Points:**
- notifyTransfer is called by msg.sender (acting as the vault)
- Deposits use address(0) as the 'from' parameter
- Withdrawals use address(0) as the 'to' parameter

### 2. test_rewardsManager_accrueUser
**Priority:** 2
**Prerequisites:** None
**Description:** Tests manual user accrual for earning points in an epoch.
**Setup:** Accrues for current epoch, using rewardsManager as vault address.

### 3. test_rewardsManager_accrueVault
**Priority:** 3
**Prerequisites:** None
**Description:** Tests manual vault accrual for calculating total points in an epoch.
**Setup:** Accrues for current epoch, using rewardsManager as vault address.

### 4. test_rewardsManager_addReward
**Priority:** 4
**Prerequisites:** epochId must be >= currentEpoch()
**Description:** Tests adding a single reward to a specific epoch.
**Setup:** Adds reward for current epoch. Tokens are pre-approved in setup.

### 5. test_rewardsManager_addBulkRewards
**Priority:** 5
**Prerequisites:** epochStart must be >= currentEpoch()
**Description:** Tests adding multiple rewards with custom amounts per epoch.
**Setup:** Creates array of 3 amounts for 3 consecutive epochs starting from current epoch.

### 6. test_rewardsManager_addBulkRewardsLinearly
**Priority:** 6
**Prerequisites:** epochStart must be >= currentEpoch()
**Description:** Tests adding rewards distributed evenly across multiple epochs.
**Setup:** Total amount (3e18) is evenly divisible by number of epochs (3).

### 7. test_rewardsManager_claimReward
**Priority:** 7
**Prerequisites:**
- epochId must be < currentEpoch()
- User must have balance during epoch (notifyTransfer called)
- Rewards must be added
**Description:** Tests claiming rewards for non-emitting vaults (most gas efficient).
**Setup:**
1. Add reward for current epoch
2. Notify transfer to give user balance
3. Warp to next epoch
4. Claim for previous epoch

### 8. test_rewardsManager_claimRewardEmitting
**Priority:** 8
**Prerequisites:** Same as claimReward
**Description:** Tests claiming rewards for vaults that emit themselves as rewards.
**Setup:** Same as claimReward but uses claimRewardEmitting function.

### 9. test_rewardsManager_claimRewardReferenceEmitting
**Priority:** 9
**Prerequisites:** Same as claimReward
**Description:** Tests reference implementation of claim with full on-chain storage.
**Setup:** Same as claimReward but uses claimRewardReferenceEmitting (most expensive).

### 10. test_rewardsManager_claimRewards
**Priority:** 10
**Prerequisites:** Same as claimReward (for all epochs)
**Description:** Tests bulk claiming for multiple epochs/vaults/tokens/users.
**Setup:**
- Creates arrays with 1 entry each
- Same setup as claimReward
- Demonstrates batch claiming interface

### 11. test_rewardsManager_claimBulkTokensOverMultipleEpochs
**Priority:** 11
**Prerequisites:**
- epochEnd must be < currentEpoch()
- User must have balance during epochs
- Rewards must be added
**Description:** Tests optimized bulk claiming over multiple epochs.
**Setup:**
- Uses 2 different tokens (token[0] and token[1])
- Adds rewards for both tokens
- Claims all in one transaction

### 12. test_rewardsManager_reap
**Priority:** 12
**Prerequisites:** Same as claimBulkTokensOverMultipleEpochs
**Description:** Tests destructive optimized claim for non-emitting vaults (most gas efficient).
**Setup:**
- Uses OptimizedClaimParams struct
- Switches to actor 0 (who has the balance)
- Deletes storage to save gas on claim

### 13. test_rewardsManager_tear
**Priority:** 13
**Prerequisites:** Same as claimBulkTokensOverMultipleEpochs
**Description:** Tests destructive optimized claim for emitting vaults.
**Setup:**
- Uses OptimizedClaimParams struct
- Same as reap but handles self-emitting vaults
- More expensive than reap due to contract balance tracking

## Common Patterns

### Time Manipulation
All claim tests use `vm.warp(block.timestamp + 604800)` to move forward one epoch (604800 seconds = 1 week).

### Vault Address
Tests use `address(rewardsManager)` as the vault address since msg.sender in notifyTransfer becomes the vault.

### Token Selection
Tests use `_getAsset()` or `_getAssets()[index]` to select tokens from the pre-configured token array.

### Actor Usage
Tests use `_getActor()` to get the current actor or `switchActor(index)` to change actors.

## Key Insights

1. **No Admin Functions:** The RewardsManager has no admin-specific functions. All functions are permissionless.

2. **Epoch-Based System:** The contract operates on a weekly epoch system (604800 seconds per epoch).

3. **Point Accrual:** Users earn points based on balance * time in vault during an epoch.

4. **Claim Variants:**
   - `claimReward`: Most gas efficient for non-emitting vaults
   - `claimRewardEmitting`: For vaults that emit themselves
   - `claimRewardReferenceEmitting`: Reference implementation (least efficient)
   - `reap`: Destructive optimized claim (non-emitting)
   - `tear`: Destructive optimized claim (emitting)

5. **Testing Strategy:** Tests follow dependency order from testing_priority.md, ensuring prerequisite functions are tested before dependent ones.

## Echidna Verification

Echidna successfully runs with the following results:
- Coverage: 15192 unique instructions
- Corpus: 14 sequences
- Total calls: 10231 (test limit reached)
- All target functions are reachable and can be fuzzed

## No Reverting Handlers

All handler functions can execute successfully given proper setup. There are no functions that revert with justified reasons requiring documentation.
