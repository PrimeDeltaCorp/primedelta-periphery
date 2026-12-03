// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {DclexPositionManager} from "../src/DclexPositionManager.sol";
import {DclexNFTDescriptor} from "../src/DclexNFTDescriptor.sol";
import {IFactory} from "dclex-blockchain/contracts/interfaces/IFactory.sol";

contract DclexPositionManagerDescriptorGuardTest is Test {
    address factory = address(0xF00);
    address weth = address(0xBEEF);
    IFactory dclexFactory = IFactory(address(0xDF));

    function test_constructor_revertsOnZeroDescriptor() public {
        vm.expectRevert(DclexPositionManager.DclexPositionManager__ZeroTokenDescriptor.selector);
        new DclexPositionManager(factory, weth, address(0), dclexFactory);
    }

    function test_constructor_acceptsAnyNonZeroDescriptor() public {
        DclexNFTDescriptor descriptor = new DclexNFTDescriptor(address(this), "https://x/");
        DclexPositionManager npm = new DclexPositionManager(factory, weth, address(descriptor), dclexFactory);
        assertEq(address(npm.dclexFactory()), address(dclexFactory));
    }

    function test_constructor_revertsOnZeroDclexFactory() public {
        DclexNFTDescriptor descriptor = new DclexNFTDescriptor(address(this), "https://x/");
        vm.expectRevert(DclexPositionManager.DclexPositionManager__ZeroDclexFactory.selector);
        new DclexPositionManager(factory, weth, address(descriptor), IFactory(address(0)));
    }
}
