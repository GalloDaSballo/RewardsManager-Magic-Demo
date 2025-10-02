# Setup.sol Configuration Notes

## Overview
This document explains how the Setup.sol contract is configured for fuzzing the RewardsManager contract. The setup establishes the foundational state that fuzzing campaigns will operate from.

## Contract Under Test
**Target Contract**: `RewardsManager` (src/RewardsManager.sol)

The RewardsManager is a rewards distribution system that:
- Manages reward distribution across multiple epochs (weekly periods)
- Tracks user shares and points in different vaults
- Supports multiple reward tokens
- Implements various claiming strategies (standard, bulk, optimized)

## Setup Configuration

### 1. Actors
Two actors are configured for fuzzing:
```solidity
_addActor(address(0xb0b));   // Actor 1
_addActor(address(0x411c3)); // Actor 2
```

**Why two actors?**
- Allows testing of transfer scenarios between different users
- Enables testing of reward distribution fairness
- Tests multi-user interactions with vaults and epochs

**Note**: Actor addresses must be >= `address(0x100)` per the BaseSetup requirements.

### 2. Assets (Tokens)
Three ERC20 tokens are deployed with different decimal configurations:
```solidity
_newAsset(18); // Token 1: Standard 18 decimals (like ETH, DAI)
_newAsset(6);  // Token 2: 6 decimals (like USDC, USDT)
_newAsset(10); // Token 3: 10 decimals (edge case testing)
```

**Why three tokens?**
- Tests reward distribution across multiple token types
- Validates decimal handling in reward calculations
- Ensures math works correctly with different decimal precisions
- The RewardsManager supports multi-token rewards per epoch/vault

### 3. RewardsManager Deployment
```solidity
rewardsManager = new RewardsManager();
```

**Constructor behavior**:
- Sets `DEPLOY_TIME = block.timestamp`
- No additional initialization required
- No owner/admin role setup needed
- Contract is immediately ready for use

### 4. Approvals Configuration
```solidity
address[] memory approvalArray = new address[](1);
approvalArray[0] = address(rewardsManager);
```

**Why approve RewardsManager?**
- Actors need to approve RewardsManager to spend their tokens
- Required for `addReward()` functions which call `safeTransferFrom()`
- Without approvals, reward addition would revert
- Max approval (`type(uint88).max`) is set for all tokens

### 5. Asset Finalization
```solidity
_finalizeAssetDeployment(_getActors(), approvalArray, type(uint88).max);
```

**What this does**:
1. Mints tokens to all actors (Actor 1 and Actor 2)
2. Sets up infinite approvals for RewardsManager to spend actor tokens
3. Prepares the system for fuzzing without balance/approval constraints

**Amount minted**: `type(uint88).max` per token per actor
- Large enough to avoid balance constraints during fuzzing
- Prevents underflow issues in complex scenarios
- Allows extensive reward distribution testing

## Target Functions Available for Fuzzing

### RewardsManager Functions (from RewardsManagerTargets.sol):
1. `accrueUser()` - Accrue points for a user in an epoch
2. `accrueVault()` - Accrue total points for a vault in an epoch
3. `addReward()` - Add rewards for a specific epoch/vault/token
4. `addBulkRewards()` - Add custom rewards across multiple epochs
5. `addBulkRewardsLinearly()` - Add evenly distributed rewards across epochs
6. `claimReward()` - Claim rewards for a specific epoch (non-emitting vault)
7. `claimRewardEmitting()` - Claim rewards (emitting vault version)
8. `claimRewardReferenceEmitting()` - Reference implementation for claiming
9. `claimBulkTokensOverMultipleEpochs()` - Bulk claim across epochs
10. `claimRewards()` - Batch claim multiple rewards
11. `notifyTransfer()` - Notify about balance changes (deposits/withdrawals/transfers)
12. `reap()` - Optimized bulk claim (non-emitting vaults)
13. `tear()` - Optimized bulk claim (emitting vaults)

### Manager Functions (from ManagersTargets.sol):
1. `switchActor()` - Change which actor is performing actions
2. `switch_asset()` - Change which token is being used
3. `add_new_asset()` - Deploy and add a new token
4. `asset_approve()` - Approve token spending
5. `asset_mint()` - Mint tokens to an address

## Key Design Decisions

### Why No Vault Mock?
The RewardsManager uses arbitrary addresses as "vault" identifiers. It doesn't call into vault contracts, so no mock is needed. The fuzzer can pass any address as a vault parameter.

### Why No Proxy Pattern?
The RewardsManager is deployed as a simple implementation contract without a proxy:
- No upgradeable functionality in the original contract
- Simpler deployment = faster fuzzing iterations
- No admin roles to manage

### Why These Modifiers?
Two modifiers are available:
```solidity
modifier asAdmin {
    vm.prank(address(this));
    _;
}

modifier asActor {
    vm.prank(address(_getActor()));
    _;
}
```

**Usage**:
- `asActor`: Used for most target functions (simulates user actions)
- `asAdmin`: Available but rarely needed (RewardsManager has no admin functions)
- The test contract itself can be used as a special actor (e.g., for self-emitting vaults)

## Epoch System
The RewardsManager operates on an epoch-based system:
- Epoch duration: `SECONDS_PER_EPOCH = 604800` (1 week)
- First epoch: ID = 1 (epoch 0 is used as null flag)
- Current epoch: `(block.timestamp - DEPLOY_TIME) / SECONDS_PER_EPOCH + 1`

**Fuzzing consideration**: The fuzzer can manipulate `block.timestamp` via Echidna to test across different epochs.

## Common Fuzzing Patterns

### Pattern 1: Deposit -> Add Rewards -> Claim
```
1. notifyTransfer(address(0), user, amount) // Deposit
2. addReward(epochId, vault, token, rewardAmount)
3. [Advance to next epoch]
4. claimReward(epochId, vault, token, user)
```

### Pattern 2: Multi-epoch Bulk Operations
```
1. Multiple deposits across epochs
2. addBulkRewardsLinearly(epochStart, epochEnd, ...)
3. [Advance past epochEnd]
4. claimBulkTokensOverMultipleEpochs(...)
```

### Pattern 3: Transfer Testing
```
1. notifyTransfer(address(0), user1, amount) // Deposit
2. notifyTransfer(user1, user2, amount) // Transfer
3. notifyTransfer(user2, address(0), amount) // Withdraw
```

## Verification Commands

### Build Verification
```bash
forge build
```
Expected: Compilation success (warnings about unused imports are acceptable)

### Unit Test Verification
```bash
forge test --match-contract CryticToFoundry -vvv
```
Expected: `test_crytic()` passes without reverts

### Echidna Verification
```bash
echidna . --contract CryticTester --config echidna.yaml --format text --test-limit 50000 --disable-slither --test-mode exploration
```
Expected:
- Logs showing "New coverage: X instr, Y contracts, Z seqs in corpus"
- Test limit reached (50000+ tests)
- Corpus and coverage saved successfully

## Setup Success Criteria Met

- Forge build: PASS
- Forge test: PASS
- Echidna execution: PASS
- Coverage generation: PASS
- No setup reverts: PASS

## Notes for Future Modifications

### Adding New Actors
```solidity
_addActor(address(0x12345)); // Address must be >= 0x100
```
Then re-run `_finalizeAssetDeployment()` with updated actor array.

### Adding New Tokens
```solidity
_newAsset(decimals); // Before _finalizeAssetDeployment()
```
Update approval array if the new token needs special handling.

### Adding Vault Mocks (if needed)
If future testing requires actual vault behavior:
1. Create mock in separate file
2. Deploy in setup()
3. Use mock address in target functions

### Configurable Parameters
The following parameters can be modified via target functions during fuzzing:
- Token balances (via `asset_mint()`)
- Token approvals (via `asset_approve()`)
- Active actor (via `switchActor()`)
- Active asset/token (via `switch_asset()`)
- New tokens (via `add_new_asset()`)

Constructor-only parameters:
- RewardsManager.DEPLOY_TIME (immutable, set at deployment)
- Initial actor addresses (can add more, but initial set at setup)

## Troubleshooting

### Issue: Fuzzing finds no coverage
**Solution**: Ensure `_finalizeAssetDeployment()` is called. Without it, actors have no tokens.

### Issue: "already claimed" reverts
**Expected**: This is correct behavior when claiming the same reward twice.

### Issue: "only ended epochs" reverts
**Expected**: Cannot claim rewards for current or future epochs. Ensure epoch has ended.

### Issue: Math underflow in claims
**Check**: Ensure sufficient points accrued before claiming. May need to call `accrueUser()`/`accrueVault()`.

## Summary

The Setup.sol configuration provides a complete testing environment for the RewardsManager:
- 2 actors with funded token balances
- 3 tokens with different decimals for comprehensive testing
- Infinite approvals for seamless reward operations
- Clean deployment without complex initialization
- All prerequisites met for successful fuzzing campaigns

The setup enables thorough testing of:
- Multi-token reward distribution
- Cross-epoch reward accounting
- Multi-user interactions
- Various claiming strategies
- Edge cases in decimal handling and point calculations

---

# Phase 4 Setup Modifications

## Problem Identified During Testing

The original setup created 3 ERC20 tokens with different decimals but only called `_finalizeAssetDeployment()` once at the end. This meant only the LAST created asset (Token 3) had:
- Tokens minted to actors
- Approvals set for RewardsManager

Tokens 1 and 2 had no balances or approvals, causing test failures.

## Root Cause

The `_newAsset()` function sets an internal `__asset` variable to track the currently active asset. The `_finalizeAssetDeployment()` function operates on this `__asset` via `_getAsset()`. When multiple assets are created, only the last one remains active.

## Solution Implemented

Modified the setup to explicitly finalize deployment for each asset:

```solidity
// 3. Create assets (tokens) using AssetManager
_newAsset(DECIMALS_TOKEN_1); // Token with 18 decimals
_newAsset(DECIMALS_TOKEN_2); // Token with 6 decimals
_newAsset(DECIMALS_TOKEN_3); // Token with 10 decimals

// 4. Set up approval array for contracts that need token access
address[] memory approvalArray = new address[](1);
approvalArray[0] = address(rewardsManager);

// 5. Finalize asset deployment (mints to actors and sets approvals)
address[] memory actors = _getActors();

_switchAsset(0);
_finalizeAssetDeployment(actors, approvalArray, type(uint88).max);

_switchAsset(1);
_finalizeAssetDeployment(actors, approvalArray, type(uint88).max);

_switchAsset(2);
_finalizeAssetDeployment(actors, approvalArray, type(uint88).max);
```

## Changes Made

1. **Multiple Finalization Calls:** Called `_finalizeAssetDeployment()` three times, once per token
2. **Asset Switching:** Used `_switchAsset(index)` to switch active asset before each finalization
3. **Actor Array Caching:** Stored `_getActors()` result in local variable for reuse

## Impact

After this modification:
- All 3 tokens have proper balances minted to all actors
- All 3 tokens have approvals set for the RewardsManager contract
- All 14 unit tests pass successfully
- Echidna can properly fuzz using any of the 3 tokens

## Lessons Learned

When using AssetManager:
1. Always finalize each asset individually after creation
2. The `__asset` internal variable tracks only ONE active asset at a time
3. Use `_switchAsset(index)` to change the active asset
4. Don't assume `_finalizeAssetDeployment()` applies to all created assets
