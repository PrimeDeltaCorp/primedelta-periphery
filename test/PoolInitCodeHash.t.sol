// SPDX-License-Identifier: GPL-2.0-or-later
pragma solidity ^0.8.12;

import "forge-std/Test.sol";
import {PoolAddress} from "@uniswap/v3-periphery/contracts/libraries/PoolAddress.sol";
import {UniswapV3Pool} from "@uniswap/v3-core/contracts/UniswapV3Pool.sol";

/// @notice Pins PoolAddress.POOL_INIT_CODE_HASH to the hash of the pool that a
/// full `forge build` of this repo compiles (solc 0.8.39, protocol fee fixed at
/// 7|7), i.e. the pool a fresh factory deployed from this repo creates.
///
/// Why this test exists (read before changing):
/// - Quoter / SwapRouter / NPM derive pool addresses via CREATE2 using the
///   PoolAddress.POOL_INIT_CODE_HASH literal.
/// - If the literal disagrees with the hash of the factory a periphery
///   contract points at, every quote/swap/mint reverts (the periphery
///   contract calls a nonexistent address).
/// - One test compares two constants, so that changing the literal is a
///   deliberate, reviewed edit. The other compares
///   `keccak256(type(UniswapV3Pool).creationCode)` of this build with
///   FRESH_FACTORY_POOL, so a solc, v3-core or foundry.toml change fails CI
///   until the hash a fresh factory would bake is updated. It does not read the
///   literal, so pinning an existing factory's hash for one run still passes.
/// - The existing factories listed below were deployed with older hashes.
///   Run `script/VerifyPoolInitCodeHashLive.s.sol --rpc-url <env>` before
///   any V3 periphery deploy against an existing factory.
contract PoolInitCodeHashTest is Test {
    /// @dev The hash is PER-FACTORY. Probed on-chain 2026-07-27 (dev 2026-12-01) by
    /// CREATE2-deriving the WDEL/dUSD/3000 pool from a candidate hash and comparing it
    /// against what `Factory.getPool` returns:
    ///
    ///   dev      factory 0x120d127e6419eda46A551D601966c43070f6E05F -> 0x717e89ac… (current; 0x778e8Cad… same hash, superseded)
    ///   mainnet  factory 0x3FfFBb81bE72ABFEC5754501BCe441088CBE3e33 -> 0x717e89ac… (gone since the mainnet re-genesis)
    ///   testnet  factory 0x28Fe900fc0Cc1749B132dCE753d5cB5bcA8cF678 -> 0xd1e22371…
    ///   retired dev factory 0x948B3c65… matches neither (a third lineage).
    ///
    /// Pinned to the pool that fixes its protocol fee at 7|7 (PrimeDeltaCorp/v3-core),
    /// which is what a clean, fully recursive checkout compiles to — so
    /// DeployV3Production's fresh-factory guard passes. The factories above predate it.
    ///
    /// ⚠ A periphery-only redeploy against one of the factories above needs that
    /// factory's hash instead; change both this constant and the literal for that run,
    /// or redeploy the factory from a clean checkout. Whatever you pin,
    /// VerifyPoolInitCodeHashLive against the TARGET rpc is the deciding guard.
    bytes32 internal constant CANONICAL =
        0xee87defc1fe80dba21981f1815bd49928f3ed6138dedcf0fe0ad21aa7fe9d9bd;

    bytes32 internal constant FRESH_FACTORY_POOL =
        0xee87defc1fe80dba21981f1815bd49928f3ed6138dedcf0fe0ad21aa7fe9d9bd;

    function test_freshFactoryPoolHashMatchesTheCompiledPool() public pure {
        assertEq(keccak256(type(UniswapV3Pool).creationCode), FRESH_FACTORY_POOL);
    }

    function test_poolInitCodeHashIsPinnedCanonical() public pure {
        assertEq(
            PoolAddress.POOL_INIT_CODE_HASH,
            CANONICAL,
            "PoolAddress.POOL_INIT_CODE_HASH literal does NOT match the canonical value pinned in this test. Either you mutated the literal without updating CANONICAL here (do not), or a fresh V3 factory was deployed and you must re-extract the canonical hash from the new NPM (see PoolAddress.sol natspec) and update BOTH this constant AND the literal."
        );
    }
}
