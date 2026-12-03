// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {DclexNFTDescriptor} from "../src/DclexNFTDescriptor.sol";
import {INonfungiblePositionManager} from "@uniswap/v3-periphery/contracts/interfaces/INonfungiblePositionManager.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";

contract DclexNFTDescriptorTest is Test {
    address admin = address(0xA11CE);
    address other = address(0xB0B);

    function test_tokenURI_concatenatesBaseURIAndTokenId() public {
        DclexNFTDescriptor d = new DclexNFTDescriptor(admin, "https://api-dev.primedelta.io/nft/positions/");
        string memory uri = d.tokenURI(INonfungiblePositionManager(address(0)), 42);
        assertEq(uri, "https://api-dev.primedelta.io/nft/positions/42/");
    }

    function test_constructor_rejectsBaseURIWithoutTrailingSlash() public {
        vm.expectRevert(DclexNFTDescriptor.DclexNFTDescriptor__MissingTrailingSlash.selector);
        new DclexNFTDescriptor(admin, "https://api-dev.primedelta.io/nft/positions");
    }

    function test_constructor_rejectsZeroAdmin() public {
        vm.expectRevert(DclexNFTDescriptor.DclexNFTDescriptor__ZeroAdmin.selector);
        new DclexNFTDescriptor(address(0), "https://x/");
    }

    function test_constructor_grantsTheAdminRole() public {
        DclexNFTDescriptor d = new DclexNFTDescriptor(admin, "https://a/");
        assertTrue(d.hasRole(d.DEFAULT_ADMIN_ROLE(), admin));
        assertFalse(d.hasRole(d.DEFAULT_ADMIN_ROLE(), other));
        assertFalse(d.hasRole(d.DEFAULT_ADMIN_ROLE(), address(this)));
    }

    function test_setBaseURI_onlyAdmin() public {
        DclexNFTDescriptor d = new DclexNFTDescriptor(admin, "https://a/");
        bytes32 role = d.DEFAULT_ADMIN_ROLE();
        vm.prank(other);
        vm.expectRevert(abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, other, role));
        d.setBaseURI("https://b/");

        vm.prank(admin);
        d.setBaseURI("https://b/");
        assertEq(d.baseURI(), "https://b/");
    }

    function test_setBaseURI_rejectsMissingSlash() public {
        DclexNFTDescriptor d = new DclexNFTDescriptor(admin, "https://a/");
        vm.prank(admin);
        vm.expectRevert(DclexNFTDescriptor.DclexNFTDescriptor__MissingTrailingSlash.selector);
        d.setBaseURI("https://b");
    }

    function test_adminRoleRotation_movesControl() public {
        DclexNFTDescriptor d = new DclexNFTDescriptor(admin, "https://a/");
        bytes32 role = d.DEFAULT_ADMIN_ROLE();
        vm.startPrank(admin);
        d.grantRole(role, other);
        d.renounceRole(role, admin);
        vm.stopPrank();

        vm.prank(admin);
        vm.expectRevert(abi.encodeWithSelector(IAccessControl.AccessControlUnauthorizedAccount.selector, admin, role));
        d.setBaseURI("https://b/");

        vm.prank(other);
        d.setBaseURI("https://b/");
        assertEq(d.baseURI(), "https://b/");
    }
}
