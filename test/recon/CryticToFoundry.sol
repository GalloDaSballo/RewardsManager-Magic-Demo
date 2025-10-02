// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

import {Test} from "forge-std/Test.sol";
import {TargetFunctions} from "./TargetFunctions.sol";
import {FoundryAsserts} from "@chimera/FoundryAsserts.sol";
import "forge-std/console2.sol";
import "src/RewardsManager.sol";

contract CryticToFoundry is Test, TargetFunctions, FoundryAsserts {
    function setUp() public {
        setup();
    }

    function test_crytic() public {
        // TODO: add failing property tests here for debugging
    }

    // Test 1: rewardsManager_notifyTransfer - no prerequisite
    function test_rewardsManager_notifyTransfer() public {
        address to = _getActor();

        // notifyTransfer expects address(0) as 'from' for deposits
        rewardsManager_notifyTransfer(address(0), to, 1e18);
    }

    // Test 2: rewardsManager_accrueUser - no prerequisite
    function test_rewardsManager_accrueUser() public {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = address(rewardsManager);
        address user = _getActor();

        rewardsManager_accrueUser(epochId, vault, user);
    }

    // Test 3: rewardsManager_accrueVault - no prerequisite
    function test_rewardsManager_accrueVault() public {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = address(rewardsManager);

        rewardsManager_accrueVault(epochId, vault);
    }

    // Test 4: rewardsManager_addReward - epochId must be >= currentEpoch()
    function test_rewardsManager_addReward() public {
        uint256 epochId = rewardsManager.currentEpoch();
        address vault = address(rewardsManager);
        address token = _getAsset();
        uint256 amount = 1e18;

        rewardsManager_addReward(epochId, vault, token, amount);
    }

    // Test 5: rewardsManager_addBulkRewards - epochStart must be >= currentEpoch()
    function test_rewardsManager_addBulkRewards() public {
        uint256 epochStart = rewardsManager.currentEpoch();
        uint256 epochEnd = epochStart + 2;
        address vault = address(rewardsManager);
        address token = _getAsset();

        uint256[] memory amounts = new uint256[](3);
        amounts[0] = 1e18;
        amounts[1] = 2e18;
        amounts[2] = 3e18;

        rewardsManager_addBulkRewards(epochStart, epochEnd, vault, token, amounts);
    }

    // Test 6: rewardsManager_addBulkRewardsLinearly - epochStart must be >= currentEpoch()
    function test_rewardsManager_addBulkRewardsLinearly() public {
        uint256 epochStart = rewardsManager.currentEpoch();
        uint256 epochEnd = epochStart + 2;
        address vault = address(rewardsManager);
        address token = _getAsset();
        uint256 total = 3e18;

        rewardsManager_addBulkRewardsLinearly(epochStart, epochEnd, vault, token, total);
    }

    // Test 7: rewardsManager_claimReward
    function test_rewardsManager_claimReward() public {
        // Setup: add rewards and notify transfer for past epoch
        address vault = address(rewardsManager);
        address token = _getAsset();
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Add reward for current epoch
        rewardsManager_addReward(currentEpoch, vault, token, 1e18);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Now claim for previous epoch
        uint256 epochToClaim = currentEpoch;
        rewardsManager_claimReward(epochToClaim, vault, token, user);
    }

    // Test 8: rewardsManager_claimRewardEmitting
    function test_rewardsManager_claimRewardEmitting() public {
        // Setup: add rewards and notify transfer for past epoch
        address vault = address(rewardsManager);
        address token = _getAsset();
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Add reward for current epoch
        rewardsManager_addReward(currentEpoch, vault, token, 1e18);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Now claim for previous epoch
        uint256 epochToClaim = currentEpoch;
        rewardsManager_claimRewardEmitting(epochToClaim, vault, token, user);
    }

    // Test 9: rewardsManager_claimRewardReferenceEmitting
    function test_rewardsManager_claimRewardReferenceEmitting() public {
        // Setup: add rewards and notify transfer for past epoch
        address vault = address(rewardsManager);
        address token = _getAsset();
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Add reward for current epoch
        rewardsManager_addReward(currentEpoch, vault, token, 1e18);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Now claim for previous epoch
        uint256 epochToClaim = currentEpoch;
        rewardsManager_claimRewardReferenceEmitting(epochToClaim, vault, token, user);
    }

    // Test 10: rewardsManager_claimRewards
    function test_rewardsManager_claimRewards() public {
        // Setup: add rewards and notify transfer for past epoch
        address vault = address(rewardsManager);
        address token = _getAsset();
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        // Add reward for current epoch
        rewardsManager_addReward(currentEpoch, vault, token, 1e18);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Prepare arrays for claimRewards
        uint256[] memory epochs = new uint256[](1);
        epochs[0] = currentEpoch;

        address[] memory vaults = new address[](1);
        vaults[0] = vault;

        address[] memory tokens = new address[](1);
        tokens[0] = token;

        address[] memory users = new address[](1);
        users[0] = user;

        rewardsManager_claimRewards(epochs, vaults, tokens, users);
    }

    // Test 11: rewardsManager_claimBulkTokensOverMultipleEpochs
    function test_rewardsManager_claimBulkTokensOverMultipleEpochs() public {
        // Setup: add rewards and notify transfer for past epochs
        address vault = address(rewardsManager);
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        address[] memory tokens = new address[](2);
        tokens[0] = _getAssets()[0];
        tokens[1] = _getAssets()[1];

        // Add rewards for current epoch
        rewardsManager_addReward(currentEpoch, vault, tokens[0], 1e18);
        rewardsManager_addReward(currentEpoch, vault, tokens[1], 2e6);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Claim for previous epoch
        rewardsManager_claimBulkTokensOverMultipleEpochs(currentEpoch, currentEpoch, vault, tokens, user);
    }

    // Test 12: rewardsManager_reap
    function test_rewardsManager_reap() public {
        // Setup: add rewards and notify transfer for past epochs
        address vault = address(rewardsManager);
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        address[] memory tokens = new address[](2);
        tokens[0] = _getAssets()[0];
        tokens[1] = _getAssets()[1];

        // Add rewards for current epoch
        rewardsManager_addReward(currentEpoch, vault, tokens[0], 1e18);
        rewardsManager_addReward(currentEpoch, vault, tokens[1], 2e6);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Prepare OptimizedClaimParams
        RewardsManager.OptimizedClaimParams memory params = RewardsManager.OptimizedClaimParams({
            epochStart: currentEpoch,
            epochEnd: currentEpoch,
            vault: vault,
            tokens: tokens
        });

        // Switch to the user who has the balance
        switchActor(0);
        rewardsManager_reap(params);
    }

    // Test 13: rewardsManager_tear
    function test_rewardsManager_tear() public {
        // Setup: add rewards and notify transfer for past epochs
        address vault = address(rewardsManager);
        address user = _getActor();
        uint256 currentEpoch = rewardsManager.currentEpoch();

        address[] memory tokens = new address[](2);
        tokens[0] = _getAssets()[0];
        tokens[1] = _getAssets()[1];

        // Add rewards for current epoch
        rewardsManager_addReward(currentEpoch, vault, tokens[0], 1e18);
        rewardsManager_addReward(currentEpoch, vault, tokens[1], 2e6);

        // Notify transfer to give user balance
        rewardsManager_notifyTransfer(address(0), user, 1e18);

        // Move to next epoch
        vm.warp(block.timestamp + 604800);

        // Prepare OptimizedClaimParams
        RewardsManager.OptimizedClaimParams memory params = RewardsManager.OptimizedClaimParams({
            epochStart: currentEpoch,
            epochEnd: currentEpoch,
            vault: vault,
            tokens: tokens
        });

        // Switch to the user who has the balance
        switchActor(0);
        rewardsManager_tear(params);
    }
}
