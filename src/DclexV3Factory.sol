// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {UniswapV3Factory} from "@uniswap/v3-core/contracts/UniswapV3Factory.sol";

/// @title DclexV3Factory
/// @notice Restricts pool creation to factory owner only.
/// Uses V3Factory's native owner pattern (not OZ Ownable).
/// setOwner is owner-only too; this V3 fork has no fee setters.
contract DclexV3Factory is UniswapV3Factory {
    address public pendingOwner;

    event OwnershipTransferStarted(address indexed previousOwner, address indexed newOwner);

    error DclexV3Factory__ZeroOwner();
    error DclexV3Factory__NotPendingOwner();

    /// @notice Override createPool to restrict to owner only
    function createPool(
        address tokenA,
        address tokenB,
        uint24 fee
    ) public override returns (address pool) {
        require(msg.sender == owner, "DclexV3Factory: caller is not owner");
        return super.createPool(tokenA, tokenB, fee);
    }

    function setOwner(address _owner) external override {
        require(msg.sender == owner, "DclexV3Factory: caller is not owner");
        if (_owner == address(0)) revert DclexV3Factory__ZeroOwner();
        address nominee = _owner == owner ? address(0) : _owner;
        pendingOwner = nominee;
        emit OwnershipTransferStarted(owner, nominee);
    }

    function acceptOwnership() external {
        if (msg.sender != pendingOwner) revert DclexV3Factory__NotPendingOwner();
        emit OwnerChanged(owner, msg.sender);
        owner = msg.sender;
        delete pendingOwner;
    }
}
