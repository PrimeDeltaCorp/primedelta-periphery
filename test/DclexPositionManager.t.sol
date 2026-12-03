// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.26;

import {Test, Vm} from "forge-std/Test.sol";
import {DclexPositionManager} from "../src/DclexPositionManager.sol";
import {IFactory} from "dclex-blockchain/contracts/interfaces/IFactory.sol";
import {Factory} from "dclex-blockchain/contracts/dclex/Factory.sol";
import {DigitalIdentity} from "dclex-blockchain/contracts/dclex/DigitalIdentity.sol";
import {DeployDclex} from "dclex-protocol/script/DeployDclex.s.sol";
import {IERC721Errors} from "@openzeppelin/contracts/interfaces/draft-IERC6093.sol";

// Exposes internal mint/transfer/burn so the DID gate can be exercised
// without spinning up the full V3 factory + pool stack.
contract DclexPositionManagerHarness is DclexPositionManager {
    constructor(
        address factory,
        address weth,
        address descriptor,
        IFactory _dclexFactory
    ) DclexPositionManager(factory, weth, descriptor, _dclexFactory) {}

    function harness_mint(address to, uint256 tokenId) external {
        _mint(to, tokenId);
    }

    function harness_transfer(address from, address to, uint256 tokenId) external {
        _transfer(from, to, tokenId);
    }

    function harness_burn(uint256 tokenId) external {
        _burn(tokenId);
    }
}

contract DclexPositionManagerTest is Test {
    address constant ADMIN = 0x70997970C51812dc3A010C7d01b50e0d17dc79C8;
    address constant MASTER_ADMIN = 0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC;

    DclexPositionManagerHarness private npm;
    Factory private dclexFactory;
    DigitalIdentity private did;
    address private signatureUtils;
    address private verifiedA;
    address private verifiedB;
    address private verifiedC;
    address private notVerified;

    function setUp() public {
        DeployDclex deployer = new DeployDclex();
        DeployDclex.DclexContracts memory c = deployer.run(ADMIN, MASTER_ADMIN);
        dclexFactory = c.stocksFactory;
        did = c.digitalIdentity;
        signatureUtils = address(c.signatureUtils);

        npm = new DclexPositionManagerHarness(
            makeAddr("v3Factory"),
            makeAddr("weth"),
            makeAddr("descriptor"),
            dclexFactory
        );

        verifiedA = makeAddr("verifiedA");
        verifiedB = makeAddr("verifiedB");
        verifiedC = makeAddr("verifiedC");
        notVerified = makeAddr("notVerified");

        vm.startPrank(ADMIN);
        did.mintAdmin(verifiedA, 0, bytes32(0));
        did.mintAdmin(verifiedB, 0, bytes32(0));
        did.mintAdmin(verifiedC, 0, bytes32(0));
        vm.stopPrank();
    }

    function testMintToVerifiedSucceeds() public {
        npm.harness_mint(verifiedA, 1);
        assertEq(npm.ownerOf(1), verifiedA);
    }

    function testMintToUnverifiedReverts() public {
        vm.expectRevert(
            DclexPositionManager.DclexPositionManager__TransferNotAllowed.selector
        );
        npm.harness_mint(notVerified, 1);
    }

    function testTransferBetweenVerifiedSucceeds() public {
        npm.harness_mint(verifiedA, 1);
        npm.harness_transfer(verifiedA, verifiedB, 1);
        assertEq(npm.ownerOf(1), verifiedB);
    }

    function testTransferToUnverifiedReverts() public {
        npm.harness_mint(verifiedA, 1);
        vm.expectRevert(
            DclexPositionManager.DclexPositionManager__TransferNotAllowed.selector
        );
        npm.harness_transfer(verifiedA, notVerified, 1);
    }

    function _replaceDID() private returns (DigitalIdentity newDid) {
        newDid = new DigitalIdentity("New DID", "NDID", signatureUtils);
        vm.prank(ADMIN);
        dclexFactory.setDID(address(newDid));
    }

    function testDidFollowsFactoryAfterSetDID() public {
        assertEq(address(npm.did()), address(did));
        DigitalIdentity newDid = _replaceDID();
        assertEq(address(npm.did()), address(newDid));
    }

    function testMintToHolderOfReplacedDIDRevertsAfterSetDID() public {
        _replaceDID();
        vm.expectRevert(
            DclexPositionManager.DclexPositionManager__TransferNotAllowed.selector
        );
        npm.harness_mint(verifiedA, 1);
    }

    function testMintToHolderOfNewDIDSucceedsAfterSetDID() public {
        DigitalIdentity newDid = _replaceDID();
        newDid.mintAdmin(notVerified, 0, bytes32(0));
        npm.harness_mint(notVerified, 1);
        assertEq(npm.ownerOf(1), notVerified);
    }

    function testTransferToHolderOfReplacedDIDRevertsAfterSetDID() public {
        npm.harness_mint(verifiedA, 1);
        DigitalIdentity newDid = _replaceDID();
        newDid.mintAdmin(verifiedA, 0, bytes32(0));
        vm.prank(verifiedA);
        vm.expectRevert(
            DclexPositionManager.DclexPositionManager__TransferNotAllowed.selector
        );
        npm.transferFrom(verifiedA, verifiedB, 1);
    }

    function testTransferFromHolderOfReplacedDIDRevertsAfterSetDID() public {
        npm.harness_mint(verifiedA, 1);
        DigitalIdentity newDid = _replaceDID();
        newDid.mintAdmin(verifiedB, 0, bytes32(0));
        vm.prank(verifiedA);
        vm.expectRevert(
            DclexPositionManager.DclexPositionManager__TransferNotAllowed.selector
        );
        npm.transferFrom(verifiedA, verifiedB, 1);
    }

    function testTransferToHolderOfNewDIDSucceedsAfterSetDID() public {
        npm.harness_mint(verifiedA, 1);
        DigitalIdentity newDid = _replaceDID();
        newDid.mintAdmin(verifiedA, 0, bytes32(0));
        newDid.mintAdmin(notVerified, 0, bytes32(0));
        vm.prank(verifiedA);
        npm.transferFrom(verifiedA, notVerified, 1);
        assertEq(npm.ownerOf(1), notVerified);
    }

    function testBurnSkipsDIDCheck() public {
        npm.harness_mint(verifiedA, 1);
        // Burning doesn't require a DID — the position is leaving the system.
        npm.harness_burn(1);
        vm.expectRevert();
        npm.ownerOf(1);
    }

    function testStrangerCannotApprove() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(notVerified);
        vm.expectRevert(
            abi.encodeWithSelector(IERC721Errors.ERC721InvalidApprover.selector, notVerified)
        );
        npm.approve(notVerified, 1);
        assertEq(npm.getApproved(1), address(0));
    }

    function testApprovedSpenderCanTransfer() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(verifiedA);
        npm.approve(verifiedB, 1);
        assertEq(npm.getApproved(1), verifiedB);

        vm.prank(verifiedB);
        npm.transferFrom(verifiedA, verifiedB, 1);
        assertEq(npm.ownerOf(1), verifiedB);
        assertEq(npm.getApproved(1), address(0));
    }

    function testApprovedSpenderCanBurn() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(verifiedA);
        npm.approve(verifiedB, 1);

        vm.prank(verifiedB);
        npm.burn(1);
        vm.expectRevert();
        npm.ownerOf(1);
    }

    function testOperatorForAllCanApprove() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(verifiedA);
        npm.setApprovalForAll(verifiedB, true);

        vm.prank(verifiedB);
        npm.approve(notVerified, 1);
        assertEq(npm.getApproved(1), notVerified);
    }

    function testPermitGrantsAccess() public {
        (address signer, uint256 signerKey) = makeAddrAndKey("permitOwner");
        vm.prank(ADMIN);
        did.mintAdmin(signer, 0, bytes32(0));
        npm.harness_mint(signer, 1);

        uint256 deadline = block.timestamp + 1;
        bytes32 digest = keccak256(
            abi.encodePacked(
                "\x19\x01",
                npm.DOMAIN_SEPARATOR(),
                keccak256(abi.encode(npm.PERMIT_TYPEHASH(), verifiedB, uint256(1), uint256(0), deadline))
            )
        );
        (uint8 v, bytes32 r, bytes32 sig) = vm.sign(signerKey, digest);
        npm.permit(verifiedB, 1, deadline, v, r, sig);
        assertEq(npm.getApproved(1), verifiedB);

        vm.prank(verifiedB);
        npm.transferFrom(signer, verifiedB, 1);
        assertEq(npm.ownerOf(1), verifiedB);
    }

    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);

    function _approvalLogs() private returns (uint256 n) {
        Vm.Log[] memory logs = vm.getRecordedLogs();
        for (uint256 i; i < logs.length; i++) {
            if (logs[i].emitter == address(npm) && logs[i].topics[0] == Approval.selector) n++;
        }
    }

    function testApproveEmitsOneApprovalFromOwner() public {
        npm.harness_mint(verifiedA, 1);
        vm.recordLogs();
        vm.expectEmit(true, true, true, true, address(npm));
        emit Approval(verifiedA, verifiedB, 1);
        vm.prank(verifiedA);
        npm.approve(verifiedB, 1);
        assertEq(_approvalLogs(), 1);
    }

    function testTransferAndBurnEmitNoApproval() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(verifiedA);
        npm.approve(verifiedB, 1);
        vm.recordLogs();
        vm.prank(verifiedB);
        npm.transferFrom(verifiedA, verifiedC, 1);
        assertEq(_approvalLogs(), 0);

        vm.prank(verifiedC);
        npm.approve(verifiedB, 1);
        vm.recordLogs();
        vm.prank(verifiedB);
        npm.burn(1);
        assertEq(_approvalLogs(), 0);
    }

    function testApprovalClearedWhenOwnerTransfers() public {
        npm.harness_mint(verifiedA, 1);
        vm.startPrank(verifiedA);
        npm.approve(verifiedB, 1);
        npm.transferFrom(verifiedA, verifiedC, 1);
        vm.stopPrank();
        assertEq(npm.getApproved(1), address(0));

        vm.startPrank(verifiedB);
        vm.expectRevert(
            abi.encodeWithSelector(IERC721Errors.ERC721InsufficientApproval.selector, verifiedB, 1)
        );
        npm.transferFrom(verifiedC, verifiedB, 1);
        vm.expectRevert(bytes("Not approved"));
        npm.burn(1);
        vm.stopPrank();
    }

    function testApprovedSpenderCannotApproveOthers() public {
        npm.harness_mint(verifiedA, 1);
        vm.prank(verifiedA);
        npm.approve(verifiedB, 1);
        vm.prank(verifiedB);
        vm.expectRevert(
            abi.encodeWithSelector(IERC721Errors.ERC721InvalidApprover.selector, verifiedB)
        );
        npm.approve(verifiedC, 1);
    }

    function testOwnerRevokesApproval() public {
        npm.harness_mint(verifiedA, 1);
        vm.startPrank(verifiedA);
        npm.approve(verifiedB, 1);
        npm.approve(address(0), 1);
        vm.stopPrank();
        assertEq(npm.getApproved(1), address(0));
        vm.prank(verifiedB);
        vm.expectRevert(
            abi.encodeWithSelector(IERC721Errors.ERC721InsufficientApproval.selector, verifiedB, 1)
        );
        npm.transferFrom(verifiedA, verifiedB, 1);
    }

    function testApproveNonexistentTokenReverts() public {
        vm.prank(verifiedA);
        vm.expectRevert(abi.encodeWithSelector(IERC721Errors.ERC721NonexistentToken.selector, 99));
        npm.approve(verifiedB, 99);
    }
}
