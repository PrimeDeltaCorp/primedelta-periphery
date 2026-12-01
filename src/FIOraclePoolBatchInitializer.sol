// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {DclexPool} from "dclex-protocol/src/DclexPool.sol";
import {Factory} from "dclex-blockchain/contracts/dclex/Factory.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/// @title FIOraclePoolBatchInitializer
/// @notice Seeds N DclexPools with two-sided liquidity in a single tx
///         using FIOracle-signed price data. All inits run under one
///         block.timestamp, but the tx must still land within the pool's
///         `getMaxPriceStaleness()` (60 s) of the signed publishTime.
///
///         Caller must beforehand:
///         - mint a DID for this contract (Stock/Stablecoin transfers
///           require it),
///         - make sure `lpRecipient` holds a DID (`DclexPool.initialize`
///           reverts with `InvalidDID` for an unverified recipient),
///         - grant DEFAULT_ADMIN_ROLE on Factory (for forceMintStocks),
///         - give this contract INITIALIZER_ROLE on every pool
///           (`DclexPool.initialize` is `onlyRole(INITIALIZER_ROLE)`),
///         - transfer enough dUSD here to cover all pools (this contract
///           does not mint dUSD itself; mint to it via
///           `Factory.forceMintStablecoin` or a transferFrom).
///
///         `msg.value` must cover `feePerPool * pools.length`: each pool's
///         `initialize` is sent `feePerPool` for its oracle update, and the
///         excess is refunded to the caller.
contract FIOraclePoolBatchInitializer {
    /// @notice The only address allowed to call initializeAll — set to the
    /// admin who holds Factory admin during the deploy window, so the
    /// transient grant can't be used by another caller.
    address public immutable authorizedCaller;

    bytes32 private constant DEFAULT_ADMIN_ROLE = 0x00;

    error FIOraclePoolBatchInitializer__Unauthorized();
    error FIOraclePoolBatchInitializer__ZeroAddress();

    constructor(address _authorizedCaller) {
        if (_authorizedCaller == address(0)) revert FIOraclePoolBatchInitializer__ZeroAddress();
        authorizedCaller = _authorizedCaller;
    }

    struct InitParams {
        Factory factory;
        IERC20 dusdToken;
        address[] pools;
        string[] stockSymbols;
        bytes[] priceUpdateData;
        uint256 stockAmount;
        uint256 dusdAmount;
        uint256 feePerPool;
        /// @dev Receives the genesis LP of every pool seeded in this call.
        address lpRecipient;
    }

    function initializeAll(InitParams calldata p) external payable {
        if (msg.sender != authorizedCaller) revert FIOraclePoolBatchInitializer__Unauthorized();
        if (p.lpRecipient == address(0)) revert FIOraclePoolBatchInitializer__ZeroAddress();
        require(p.pools.length == p.stockSymbols.length, "len mismatch");
        require(p.pools.length == p.priceUpdateData.length, "len mismatch");

        for (uint256 i = 0; i < p.pools.length; i++) {
            DclexPool pool = DclexPool(p.pools[i]);
            address stockAddr = address(pool.stockToken());

            p.factory.forceMintStocks(p.stockSymbols[i], address(this), p.stockAmount);
            IERC20(stockAddr).approve(p.pools[i], p.stockAmount);
            p.dusdToken.approve(p.pools[i], p.dusdAmount);

            bytes[] memory data = new bytes[](1);
            data[0] = p.priceUpdateData[i];
            pool.initialize{value: p.feePerPool}(
                p.stockAmount,
                p.dusdAmount,
                p.lpRecipient,
                data
            );
        }

        if (address(this).balance > 0) {
            (bool ok, ) = msg.sender.call{value: address(this).balance}("");
            require(ok, "refund failed");
        }

        renounceFactoryAdmin(p.factory);
    }

    /// @notice Drop this helper's Factory DEFAULT_ADMIN_ROLE, for the abort path
    ///         where initializeAll never completed.
    /// @dev Restricted to `authorizedCaller`: the grant and its use are
    ///      separate transactions, and a permissionless entry point is a
    ///      repeatable deploy-griefing vector.
    function renounceFactoryAdmin(Factory factory) public {
        if (msg.sender != authorizedCaller) revert FIOraclePoolBatchInitializer__Unauthorized();
        if (factory.hasRole(DEFAULT_ADMIN_ROLE, address(this))) {
            factory.renounceRole(DEFAULT_ADMIN_ROLE, address(this));
        }
    }

    receive() external payable {}
}
