// SPDX-License-Identifier: BUSL-1.1
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {FIOracle} from "dclex-protocol/src/FIOracle.sol";
import {FIOraclePriceBlob} from "script/FIOraclePriceBlob.sol";

contract FIOraclePriceBlobTest is Test {
    function testPinnedFIOracleAcceptsTheScriptBlob() external {
        (address signer, uint256 key) = makeAddrAndKey("price signer");
        FIOracle oracle = new FIOracle(signer, address(this));
        bytes32 feedId = keccak256(abi.encodePacked(makeAddr("stock")));
        bytes[] memory data = new bytes[](1);
        data[0] = FIOraclePriceBlob.sign(key, address(oracle), feedId, 10_000_000_000, -8, uint64(block.timestamp));

        oracle.updatePriceFeeds{value: oracle.pricePerUpdate()}(data);

        assertEq(oracle.getPriceNoOlderThan(feedId, 60).price, 10_000_000_000);
    }
}
