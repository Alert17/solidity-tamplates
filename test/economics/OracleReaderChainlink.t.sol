// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {OracleReaderChainlink, IChainlinkAggregator} from "smc-templates/economics/OracleReaderChainlink.sol";

contract MockFeed is IChainlinkAggregator {
    uint8 public d;
    int256 public ans;
    uint80 public roundId;
    uint256 public updatedAt;
    uint80 public answeredIn;

    constructor(uint8 _d) { d = _d; }
    function setAnswer(int256 a, uint256 ts, uint80 r, uint80 answered) external {
        ans = a; updatedAt = ts; roundId = r; answeredIn = answered;
    }
    function decimals() external view returns (uint8) { return d; }
    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80) {
        return (roundId, ans, updatedAt, updatedAt, answeredIn);
    }
}

contract Reader is OracleReaderChainlink {
    function configure(address f, uint32 hb, int192 lo, int192 hi) external {
        _configureFeed(f, hb, lo, hi);
    }
    function read(address f) external view returns (int256, uint8) {
        return _readChainlink(f);
    }
}

contract OracleReaderChainlinkTest is Test {
    MockFeed feed;
    Reader r;

    function setUp() public {
        feed = new MockFeed(8);
        r = new Reader();
        r.configure(address(feed), 3600, 1, type(int192).max);
    }

    function test_ReadsValidAnswer() public {
        feed.setAnswer(3000 * 10**8, block.timestamp, 1, 1);
        (int256 a, uint8 d) = r.read(address(feed));
        assertEq(a, 3000 * 10**8);
        assertEq(d, 8);
    }

    function test_StaleAnswerReverts() public {
        feed.setAnswer(3000 * 10**8, block.timestamp, 1, 1);
        vm.warp(block.timestamp + 7200);
        vm.expectRevert();
        r.read(address(feed));
    }

    function test_IncompleteRoundReverts() public {
        feed.setAnswer(3000 * 10**8, block.timestamp, 5, 4);
        vm.expectRevert(OracleReaderChainlink.IncompleteRound.selector);
        r.read(address(feed));
    }

    function test_OutOfRangeReverts() public {
        feed.setAnswer(0, block.timestamp, 1, 1);
        vm.expectRevert();
        r.read(address(feed));
    }

    function test_UnconfiguredReverts() public {
        vm.expectRevert(OracleReaderChainlink.FeedNotConfigured.selector);
        r.read(address(0xDEAD));
    }
}
