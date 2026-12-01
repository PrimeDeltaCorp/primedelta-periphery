# DCLEX protocol periphery contracts

## Getting Started
You can install primedelta-periphery in your project using forge:
```
forge install PrimeDeltaCorp/primedelta-periphery
```

The main contract of interest in this repository is DclexRouter. It swaps registered tokens (DCLEX pool stocks or Uniswap V3 pool tokens) against dUSD, or one registered token for another through dUSD, in both "exact input" and "exact output" variants. It does not wrap native DEL; that is the frontend's job.

DCLEX pools read prices from FIOracle. Pass signed FIOracle updates as `priceUpdateData` (one per DCLEX stock the swap touches) and send the oracle fee as `msg.value`; the router refunds any excess. The router pulls the input token from `msg.sender`, so approve it first:
```solidity
uint256 fee = IPriceOracle(dclexRouter.dclexOracle()).getUpdateFee(priceUpdateData);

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
DCLEX periphery is licensed under the Business Source License 1.1 (`BUSL-1.1`)
