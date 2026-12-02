// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {IUniswapV3Factory} from "@uniswap/v3-core/contracts/interfaces/IUniswapV3Factory.sol";
import {DclexV3Factory} from "../src/DclexV3Factory.sol";

contract DclexV3FactoryTest is Test {
    uint24 private constant FEE_TIER = 3000;

    DclexV3Factory private factory;
    address private newOwner = makeAddr("newOwner");
    address private otherOwner = makeAddr("otherOwner");
    address private stranger = makeAddr("stranger");
    address private tokenA = makeAddr("tokenA");
    address private tokenB = makeAddr("tokenB");
    address private tokenC = makeAddr("tokenC");

    function setUp() public {
        factory = new DclexV3Factory();
    }

    function test_setOwner_revertsOnZeroAddress() public {
        vm.expectRevert(DclexV3Factory.DclexV3Factory__ZeroOwner.selector);
        factory.setOwner(address(0));
        assertEq(factory.owner(), address(this));
        assertEq(factory.pendingOwner(), address(0));
    }

    function test_setOwner_onlyOwner() public {
        vm.prank(stranger);
        vm.expectRevert(bytes("DclexV3Factory: caller is not owner"));
        factory.setOwner(stranger);

        factory.setOwner(newOwner);
        vm.prank(newOwner);
        vm.expectRevert(bytes("DclexV3Factory: caller is not owner"));
        factory.setOwner(otherOwner);

        assertEq(factory.owner(), address(this));
        assertEq(factory.pendingOwner(), newOwner);
    }

    function test_acceptOwnership_onlyPendingOwner() public {
        vm.prank(newOwner);
        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        factory.setOwner(newOwner);

        vm.prank(stranger);
        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        assertEq(factory.owner(), address(this));
        assertEq(factory.pendingOwner(), newOwner);
    }

    function test_acceptOwnership_movesOwnershipAndEmitsOwnerChanged() public {
        vm.expectEmit(address(factory));
        emit DclexV3Factory.OwnershipTransferStarted(address(this), newOwner);
        factory.setOwner(newOwner);
        assertEq(factory.owner(), address(this));
        assertEq(factory.pendingOwner(), newOwner);

        vm.expectEmit(address(factory));
        emit IUniswapV3Factory.OwnerChanged(address(this), newOwner);
        vm.prank(newOwner);
        factory.acceptOwnership();

        assertEq(factory.owner(), newOwner);
        assertEq(factory.pendingOwner(), address(0));
    }

    function test_setOwner_replacesPendingOwner() public {
        factory.setOwner(newOwner);
        factory.setOwner(otherOwner);
        assertEq(factory.pendingOwner(), otherOwner);

        vm.prank(newOwner);
        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        vm.prank(otherOwner);
        factory.acceptOwnership();
        assertEq(factory.owner(), otherOwner);
    }

    function test_setOwner_toCurrentOwnerCancelsPending() public {
        factory.setOwner(newOwner);
        vm.expectEmit(address(factory));
        emit DclexV3Factory.OwnershipTransferStarted(address(this), address(0));
        factory.setOwner(address(this));
        assertEq(factory.pendingOwner(), address(0));

        vm.prank(newOwner);
        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        vm.expectRevert(DclexV3Factory.DclexV3Factory__NotPendingOwner.selector);
        factory.acceptOwnership();

        assertEq(factory.owner(), address(this));
        assertTrue(factory.createPool(tokenA, tokenB, FEE_TIER) != address(0));
    }

    function test_createPool_followsAcceptedOwner() public {
        factory.setOwner(newOwner);

        vm.prank(newOwner);
        vm.expectRevert(bytes("DclexV3Factory: caller is not owner"));
        factory.createPool(tokenA, tokenB, FEE_TIER);
        assertTrue(factory.createPool(tokenA, tokenB, FEE_TIER) != address(0));

        vm.prank(newOwner);
        factory.acceptOwnership();

        vm.expectRevert(bytes("DclexV3Factory: caller is not owner"));
        factory.createPool(tokenA, tokenC, FEE_TIER);

        vm.prank(newOwner);
        address pool = factory.createPool(tokenA, tokenC, FEE_TIER);
        assertEq(factory.getPool(tokenA, tokenC, FEE_TIER), pool);
        assertTrue(pool != address(0));
    }
}
