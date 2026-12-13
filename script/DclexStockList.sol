// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.26;

import {Script} from "forge-std/Script.sol";

/// @notice Canonical 44-stock table shared by RedeployFIOracleAndPools
/// (deploy) and TopUpLiquidity. PrintInitCalldata
/// keeps its own copy of the same list, in the same order; the pools it
/// seeds are matched to symbols by position, so keep the two lists in step.
abstract contract DclexStockList is Script {
    struct StockInfo {
        string symbol;
    }

    function getAllStocks() internal pure returns (StockInfo[] memory stocks) {
        string[44] memory syms = [
            "AMZN", "V", "JPM", "GE", "AI", "CPNG", "DOW", "CAT", "MRK", "AMGN",
            "KO", "MSTR", "GS", "DIS", "WMT", "NVDA", "IBM", "MCD", "BA", "AXP",
            "TRV", "CVX", "JNJ", "AMC", "CSCO", "HON", "BLK", "NKE", "INTC", "MMM",
            "VZ", "NFLX", "WBA", "UNH", "TSLA", "COIN", "AAPL", "GOOG", "MSFT",
            "META", "CRM", "GME", "PG", "HD"
        ];
        stocks = new StockInfo[](44);
        for (uint256 i = 0; i < 44; i++) {
            stocks[i] = StockInfo(syms[i]);
        }
    }
}
