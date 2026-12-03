// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.26;

import {
    NonfungiblePositionManager
} from "@uniswap/v3-periphery/contracts/NonfungiblePositionManager.sol";
import {
    IDID
} from "dclex-blockchain/contracts/interfaces/IDID.sol";
import {
    IFactory
} from "dclex-blockchain/contracts/interfaces/IFactory.sol";

/// @title DclexPositionManager
/// @notice Extends NonfungiblePositionManager with DID gating: mints require
///         the recipient to hold a valid DID; transfers require both sides;
///         burns are exempt.
contract DclexPositionManager is NonfungiblePositionManager {
    IFactory public immutable dclexFactory;

    error DclexPositionManager__TransferNotAllowed();
    error DclexPositionManager__ZeroTokenDescriptor();
    error DclexPositionManager__ZeroDclexFactory();

    constructor(
        address _factory,
        address _WETH9,
        address _tokenDescriptor,
        IFactory _dclexFactory
    ) NonfungiblePositionManager(_factory, _WETH9, _tokenDescriptor) {
        if (_tokenDescriptor == address(0)) revert DclexPositionManager__ZeroTokenDescriptor();
        if (address(_dclexFactory) == address(0)) revert DclexPositionManager__ZeroDclexFactory();
        dclexFactory = _dclexFactory;
    }

    function did() public view returns (IDID) {
        return dclexFactory.getDID();
    }

    // OZ 5.x exposes only `_update` as virtual on ERC721 — `_mint`/`_transfer`
    // are non-virtual, so DID checks must happen here.
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override returns (address from) {
        from = super._update(to, tokenId, auth);
        if (to == address(0)) {
            return from;
        }
        IDID currentDID = did();
        bool allowed = from == address(0)
            ? currentDID.isValid(currentDID.getId(to))
            : currentDID.verifyTransfer(from, to);
        if (!allowed) {
            revert DclexPositionManager__TransferNotAllowed();
        }
    }
}
