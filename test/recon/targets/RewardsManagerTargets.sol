// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

import {BaseTargetFunctions} from "@chimera/BaseTargetFunctions.sol";
import {BeforeAfter} from "../BeforeAfter.sol";
import {Properties} from "../Properties.sol";
// Chimera deps
import {vm} from "@chimera/Hevm.sol";

// Helpers
import {Panic} from "@recon/Panic.sol";

import "src/RewardsManager.sol";

abstract contract RewardsManagerTargets is
    BaseTargetFunctions,
    Properties
{
    /// CUSTOM TARGET FUNCTIONS - Add your own target functions here ///

    /// @dev Clamped handler: Add reward for current epoch with clamped amounts
    /// This helps reach the addReward function more reliably
    function rewardsManager_addReward_clamped(uint8 vaultSeed, uint8 tokenSeed, uint8 amountSeed) public asActor {
        // Clamp to current epoch
        uint256 epochId = rewardsManager.currentEpoch();

        // Use mock vault addresses (actors serve as vaults)
        address vault = _getActor(); // Use current actor as vault

        // Get asset as token
        address token = _getAsset();

        // Clamp amount to reasonable range (1 to 1e12)
        uint256 amount = uint256(amountSeed) * 1e9 + 1;

        rewardsManager.addReward(epochId, vault, token, amount);
    }

    /// @dev Clamped handler: Notify transfer with deposit scenario
    function rewardsManager_notifyDeposit_clamped(uint128 amount) public asActor {
        // Clamp amount
        uint256 clampedAmount = uint256(amount % 1e18) + 1;

        // Deposit scenario: from = address(0)
        rewardsManager.notifyTransfer(address(0), _getActor(), clampedAmount);
    }

    /// @dev Clamped handler: Notify transfer with withdrawal scenario
    function rewardsManager_notifyWithdrawal_clamped(uint128 amount) public asActor {
        // Clamp amount
        uint256 clampedAmount = uint256(amount % 1e18) + 1;

        // Withdrawal scenario: to = address(0)
        rewardsManager.notifyTransfer(_getActor(), address(0), clampedAmount);
    }

    /// @dev Clamped handler: Warp time forward by small amount to test epoch transitions
    function warp_forward_small() public {
        // Warp forward by 1-7 days
        vm.warp(block.timestamp + 1 days);
    }

    /// @dev Clamped handler: Warp time forward to next epoch
    function warp_to_next_epoch() public {
        // Warp forward by exactly 1 week (1 epoch)
        vm.warp(block.timestamp + rewardsManager.SECONDS_PER_EPOCH());
    }

    /// @dev Clamped handler: Warp time forward multiple epochs
    function warp_forward_epochs(uint8 numEpochs) public {
        // Clamp to 1-10 epochs
        uint256 epochs = (uint256(numEpochs) % 10) + 1;
        vm.warp(block.timestamp + (epochs * rewardsManager.SECONDS_PER_EPOCH()));
    }

    /// @dev Clamped handler: Setup and claim reward in same epoch (should fail)
    function setup_and_claim_current_epoch() public asActor {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = _getActor();
        address token = _getAsset();
        address user = _getActor();

        // Try to claim in current epoch (should revert)
        try rewardsManager.claimReward(epochId, vault, token, user) {
            // Success - shouldn't happen
        } catch {
            // Expected to revert with "only ended epochs"
        }
    }

    /// @dev Clamped handler: Full deposit-warp-claim cycle
    function full_cycle_deposit_warp_claim(uint128 depositAmt, uint128 rewardAmt) public asActor {
        uint256 clampedDeposit = uint256(depositAmt % 1e18) + 1e6;
        uint256 clampedReward = uint256(rewardAmt % 1e18) + 1e6;

        address vault = _getActor();
        address token = _getAsset();
        address user = _getActor();

        uint256 currentEpoch = rewardsManager.currentEpoch();

        // 1. Deposit (notifyTransfer)
        rewardsManager.notifyTransfer(address(0), user, clampedDeposit);

        // 2. Add reward for current epoch
        rewardsManager.addReward(currentEpoch, vault, token, clampedReward);

        // 3. Warp to next epoch
        vm.warp(block.timestamp + rewardsManager.SECONDS_PER_EPOCH() + 1);

        // 4. Claim reward from previous epoch
        rewardsManager.claimReward(currentEpoch, vault, token, user);
    }

    /// @dev Clamped handler: Add rewards with clamped bulk amounts
    function rewardsManager_addBulkRewards_clamped(uint8 epochRange, uint8 numRewards) public asActor {
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Clamp epoch range to 1-5 epochs
        uint256 range = (uint256(epochRange) % 5) + 1;
        uint256 epochStart = currentEpoch;
        uint256 epochEnd = currentEpoch + range;

        address vault = _getActor();
        address token = _getAsset();

        // Clamp number of rewards to 1-10
        uint256 numRewardsClamped = (uint256(numRewards) % 10) + 1;

        // Create amounts array with clamped values
        uint256[] memory amounts = new uint256[](numRewardsClamped);
        for (uint256 i = 0; i < numRewardsClamped; i++) {
            amounts[i] = 1e6 * (i + 1); // Incrementing amounts
        }

        // Pad or truncate to match epoch range
        uint256[] memory finalAmounts = new uint256[](range + 1);
        for (uint256 i = 0; i <= range; i++) {
            if (i < amounts.length) {
                finalAmounts[i] = amounts[i];
            } else {
                finalAmounts[i] = 1e6;
            }
        }

        rewardsManager.addBulkRewards(epochStart, epochEnd, vault, token, finalAmounts);
    }

    /// @dev Clamped handler: Add bulk rewards linearly with valid parameters
    function rewardsManager_addBulkRewardsLinearly_clamped(uint8 epochRange) public asActor {
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Clamp epoch range to 1-5 epochs
        uint256 range = (uint256(epochRange) % 5) + 1;
        uint256 epochStart = currentEpoch;
        uint256 epochEnd = currentEpoch + range;

        address vault = _getActor();
        address token = _getAsset();

        // Total must be divisible by number of epochs
        uint256 totalEpochs = range + 1;
        uint256 total = totalEpochs * 1e6; // Guaranteed divisible

        rewardsManager.addBulkRewardsLinearly(epochStart, epochEnd, vault, token, total);
    }

    /// @dev Clamped handler: Accrue vault for current epoch
    function rewardsManager_accrueVault_current() public asActor {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = _getActor();

        rewardsManager.accrueVault(epochId, vault);
    }

    /// @dev Clamped handler: Accrue user for current epoch
    function rewardsManager_accrueUser_current() public asActor {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = _getActor();
        address user = _getActor();

        rewardsManager.accrueUser(epochId, vault, user);
    }

    /// @dev Clamped handler: Multi-epoch claim with clamped parameters
    function claim_multiple_epochs_clamped(uint8 numEpochs) public asActor {
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Can only claim past epochs
        if (currentEpoch <= 1) return;

        // Clamp number of epochs to 1-3
        uint256 epochs = (uint256(numEpochs) % 3) + 1;
        if (epochs >= currentEpoch) epochs = currentEpoch - 1;

        uint256 epochStart = currentEpoch - epochs;
        uint256 epochEnd = currentEpoch - 1;

        address vault = _getActor();
        address user = _getActor();

        // Create single token array
        address[] memory tokens = new address[](1);
        tokens[0] = _getAsset();

        rewardsManager.claimBulkTokensOverMultipleEpochs(epochStart, epochEnd, vault, tokens, user);
    }


    /// AUTO GENERATED TARGET FUNCTIONS - WARNING: DO NOT DELETE OR MODIFY THIS LINE ///

    function rewardsManager_accrueUser(uint256 epochId, address vault, address user) public asActor {
        rewardsManager.accrueUser(epochId, vault, user);
    }

    function rewardsManager_accrueVault(uint256 epochId, address vault) public asActor {
        rewardsManager.accrueVault(epochId, vault);
    }

    function rewardsManager_addBulkRewards(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256[] memory amounts) public asActor {
        rewardsManager.addBulkRewards(epochStart, epochEnd, vault, token, amounts);
    }

    function rewardsManager_addBulkRewardsLinearly(uint256 epochStart, uint256 epochEnd, address vault, address token, uint256 total) public asActor {
        rewardsManager.addBulkRewardsLinearly(epochStart, epochEnd, vault, token, total);
    }

    function rewardsManager_addReward(uint256 epochId, address vault, address token, uint256 amount) public asActor {
        rewardsManager.addReward(epochId, vault, token, amount);
    }

    function rewardsManager_claimBulkTokensOverMultipleEpochs(uint256 epochStart, uint256 epochEnd, address vault, address[] memory tokens, address user) public asActor {
        rewardsManager.claimBulkTokensOverMultipleEpochs(epochStart, epochEnd, vault, tokens, user);
    }

    function rewardsManager_claimReward(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimReward(epochId, vault, token, user);
    }

    function rewardsManager_claimRewardEmitting(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimRewardEmitting(epochId, vault, token, user);
    }

    function rewardsManager_claimRewardReferenceEmitting(uint256 epochId, address vault, address token, address user) public asActor {
        rewardsManager.claimRewardReferenceEmitting(epochId, vault, token, user);
    }

    function rewardsManager_claimRewards(uint256[] memory epochsToClaim, address[] memory vaults, address[] memory tokens, address[] memory users) public asActor {
        rewardsManager.claimRewards(epochsToClaim, vaults, tokens, users);
    }

    function rewardsManager_notifyTransfer(address from, address to, uint256 amount) public asActor {
        rewardsManager.notifyTransfer(from, to, amount);
    }

    function rewardsManager_reap(RewardsManager.OptimizedClaimParams memory params) public asActor {
        rewardsManager.reap(params);
    }

    function rewardsManager_tear(RewardsManager.OptimizedClaimParams memory params) public asActor {
        rewardsManager.tear(params);
    }
}