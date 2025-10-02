// SPDX-License-Identifier: GPL-2.0
pragma solidity ^0.8.0;

// Chimera deps
import {BaseSetup} from "@chimera/BaseSetup.sol";
import {vm} from "@chimera/Hevm.sol";

// Managers
import {ActorManager} from "@recon/ActorManager.sol";
import {AssetManager} from "@recon/AssetManager.sol";

// Helpers
import {Utils} from "@recon/Utils.sol";

// Your deps
import "src/RewardsManager.sol";

abstract contract Setup is BaseSetup, ActorManager, AssetManager, Utils {
    RewardsManager rewardsManager;

    // Configuration constants
    uint8 internal constant DECIMALS_TOKEN_1 = 18;
    uint8 internal constant DECIMALS_TOKEN_2 = 6;
    uint8 internal constant DECIMALS_TOKEN_3 = 10;

    /// === Setup === ///
    /// This contains all calls to be performed in the tester constructor, both for Echidna and Foundry
    function setup() internal virtual override {
        // 1. Add actors - addresses must be >= address(0x100)
        _addActor(address(0xb0b));   // Actor 1
        _addActor(address(0x411c3)); // Actor 2

        // 2. Deploy RewardsManager contract
        rewardsManager = new RewardsManager();

        // 3. Create assets (tokens) using AssetManager
        _newAsset(DECIMALS_TOKEN_1); // Token with 18 decimals
        _newAsset(DECIMALS_TOKEN_2); // Token with 6 decimals
        _newAsset(DECIMALS_TOKEN_3); // Token with 10 decimals

        // 4. Set up approval array for contracts that need token access
        // The RewardsManager needs approval to transfer tokens for adding rewards
        address[] memory approvalArray = new address[](1);
        approvalArray[0] = address(rewardsManager);

        // 5. Finalize asset deployment (mints to actors and sets approvals)
        // This will mint tokens to all actors and approve the RewardsManager to spend them
        // We need to finalize each asset individually
        address[] memory actors = _getActors();

        _switchAsset(0);
        _finalizeAssetDeployment(actors, approvalArray, type(uint88).max);

        _switchAsset(1);
        _finalizeAssetDeployment(actors, approvalArray, type(uint88).max);

        _switchAsset(2);
        _finalizeAssetDeployment(actors, approvalArray, type(uint88).max);
    }

    /// === MODIFIERS === ///
    /// Prank admin and actor
    
    modifier asAdmin {
        vm.prank(address(this));
        _;
    }

    modifier asActor {
        vm.prank(address(_getActor()));
        _;
    }
}
