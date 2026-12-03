// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.26;

import {
    INonfungibleTokenPositionDescriptor
} from "@uniswap/v3-periphery/contracts/interfaces/INonfungibleTokenPositionDescriptor.sol";
import {
    INonfungiblePositionManager
} from "@uniswap/v3-periphery/contracts/interfaces/INonfungiblePositionManager.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";

contract DclexNFTDescriptor is INonfungibleTokenPositionDescriptor, AccessControl {
    using Strings for uint256;

    string public baseURI;

    event BaseURISet(string newBaseURI);

    error DclexNFTDescriptor__ZeroAdmin();
    error DclexNFTDescriptor__MissingTrailingSlash();

    constructor(address _admin, string memory _baseURI) {
        if (_admin == address(0)) revert DclexNFTDescriptor__ZeroAdmin();
        _requireTrailingSlash(_baseURI);
        _grantRole(DEFAULT_ADMIN_ROLE, _admin);
        baseURI = _baseURI;
    }

    function setBaseURI(string calldata newBaseURI) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _requireTrailingSlash(newBaseURI);
        baseURI = newBaseURI;
        emit BaseURISet(newBaseURI);
    }

    function tokenURI(INonfungiblePositionManager, uint256 tokenId)
        external
        view
        override
        returns (string memory)
    {
        return string(abi.encodePacked(baseURI, tokenId.toString(), "/"));
    }

    function _requireTrailingSlash(string memory uri) private pure {
        bytes memory b = bytes(uri);
        if (b.length == 0 || b[b.length - 1] != "/") {
            revert DclexNFTDescriptor__MissingTrailingSlash();
        }
    }
}
