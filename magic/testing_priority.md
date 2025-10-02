# Testing Priority for RewardsManager Functions

These functions are ranked in order of how they should be implemented in unit tests. When creating unit tests for `CryticToFoundry` test each of the functions in this order.

## Priority Order

1. `rewardsManager_notifyTransfer`
   - no prerequisite

2. `rewardsManager_accrueUser`
   - no prerequisite

3. `rewardsManager_accrueVault`
   - no prerequisite

4. `rewardsManager_addReward`
   - epochId must be >= currentEpoch()

5. `rewardsManager_addBulkRewards`
   - epochStart must be >= currentEpoch()

6. `rewardsManager_addBulkRewardsLinearly`
   - epochStart must be >= currentEpoch()

7. `rewardsManager_claimReward`
   - epochId must be < currentEpoch()
   - user must have had balance during epoch (notifyTransfer must be called first)
   - rewards must have been added (addReward must be called first)

8. `rewardsManager_claimRewardEmitting`
   - epochId must be < currentEpoch()
   - user must have had balance during epoch (notifyTransfer must be called first)
   - rewards must have been added (addReward must be called first)

9. `rewardsManager_claimRewardReferenceEmitting`
   - epochId must be < currentEpoch()
   - user must have had balance during epoch (notifyTransfer must be called first)
   - rewards must have been added (addReward must be called first)

10. `rewardsManager_claimRewards`
    - epochId must be < currentEpoch() for all epochs
    - user must have had balance during epochs (notifyTransfer must be called first)
    - rewards must have been added (addReward must be called first)

11. `rewardsManager_claimBulkTokensOverMultipleEpochs`
    - epochEnd must be < currentEpoch()
    - user must have had balance during epochs (notifyTransfer must be called first)
    - rewards must have been added (addReward/addBulkRewards must be called first)

12. `rewardsManager_reap`
    - epochEnd must be < currentEpoch()
    - user must have had balance during epochs (notifyTransfer must be called first)
    - rewards must have been added (addReward/addBulkRewards must be called first)

13. `rewardsManager_tear`
    - epochEnd must be < currentEpoch()
    - user must have had balance during epochs (notifyTransfer must be called first)
    - rewards must have been added (addReward/addBulkRewards must be called first)