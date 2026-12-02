# DCLEX protocol periphery contracts

## Getting Started
You can install primedelta-periphery in your project using forge:
```
forge install PrimeDeltaCorp/primedelta-periphery
```
Its `blockchain`, `v3-core` and `v3-periphery` submodules (https://github.com/PrimeDeltaCorp/blockchain, https://github.com/PrimeDeltaCorp/v3-core, https://github.com/PrimeDeltaCorp/v3-periphery) are private, so `forge install` needs read access to the PrimeDeltaCorp GitHub organization.

The main contract of interest in this repository is DclexRouter. It swaps registered tokens (DCLEX pool stocks or Uniswap V3 pool tokens) against dUSD, or one registered token for another through dUSD, in both "exact input" and "exact output" variants. It takes no native DEL: wrap it into WDEL first (`WDEL.deposit`), then swap WDEL like any other registered V3 token.

DCLEX pools read prices from FIOracle. Pass signed FIOracle updates as `priceUpdateData` (one per DCLEX stock the swap touches) and send the oracle fee as `msg.value`; the router refunds any excess. The router pulls the input token from `msg.sender`, so approve it first:
```solidity
uint256 fee = dclexRouter.stockTokenToPool(address(aaplStock)).oracle().getUpdateFee(priceUpdateData);

// Buy 1 AAPL stock token with dUSD, paying at most 300 dUSD
dusd.approve(address(dclexRouter), 300e6);
dclexRouter.buyExactOutput{value: fee}(
    address(aaplStock),
    1 ether,
    300e6,
    deadline,
    priceUpdateData
);

// Sell 5 NVDA stock tokens for at least 800 dUSD
nvdaStock.approve(address(dclexRouter), 5 ether);
dclexRouter.sellExactInput{value: fee}(
    address(nvdaStock),
    5 ether,
    800e6,
    deadline,
    priceUpdateData
);

// Swap exactly 1 NVDA for at least 0.7 AAPL
nvdaStock.approve(address(dclexRouter), 1 ether);
dclexRouter.swapExactInput{value: fee}(
    address(nvdaStock),
    address(aaplStock),
    1 ether,
    0.7 ether,
    deadline,
    priceUpdateData
);

// Get exactly 1 AAPL for at most 1.5 NVDA
nvdaStock.approve(address(dclexRouter), 1.5 ether);
dclexRouter.swapExactOutput{value: fee}(
    address(nvdaStock),
    address(aaplStock),
    1 ether,
    1.5 ether,
    deadline,
    priceUpdateData
);
```

## Test
You can run the full test suite using forge:
```
forge test
```

## License
DCLEX periphery is licensed under the Business Source License 1.1 (`BUSL-1.1`), see `licenses/BUSL_LICENSE`.

These files are licensed under `GPL-2.0-or-later`, see `licenses/GPL_LICENSE`: `src/DclexPositionManager.sol` and `src/DclexV3Factory.sol`, which extend Uniswap V3 contracts, and `script/LogPoolInitCodeHash.s.sol`, `script/VerifyPoolInitCodeHashLive.s.sol`, `test/PoolInitCodeHash.t.sol` and `test/StorageLayoutGuard.t.sol`, which were GPL from the start. The `SPDX-License-Identifier` line in each file is authoritative.

Earlier versions were published under the MIT license, see `licenses/MIT_LICENSE`.
