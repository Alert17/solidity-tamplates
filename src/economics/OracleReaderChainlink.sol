// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal Chainlink aggregator interface. Declared locally to keep
///         the template free of external imports.
interface IChainlinkAggregator {
    function decimals() external view returns (uint8);
    function latestRoundData()
        external
        view
        returns (
            uint80 roundId,
            int256 answer,
            uint256 startedAt,
            uint256 updatedAt,
            uint80 answeredInRound
        );
}

/// @title  OracleReaderChainlink
/// @notice Read a Chainlink price feed with full validation: heartbeat,
///         min/max answer bounds, round-completeness.
abstract contract OracleReaderChainlink {
    struct FeedConfig {
        uint32 heartbeat; // seconds; reject answers older than this
        int192 minAnswer;
        int192 maxAnswer;
    }

    mapping(address => FeedConfig) private _feed;

    event FeedConfigured(address indexed feed, uint32 heartbeat, int192 minAnswer, int192 maxAnswer);

    error FeedNotConfigured();
    error StaleAnswer(uint256 updatedAt, uint256 deadline);
    error AnswerOutOfRange(int256 answer, int192 min, int192 max);
    error IncompleteRound();
    error InvalidRange();

    function _configureFeed(address feed, uint32 heartbeat, int192 minAnswer, int192 maxAnswer)
        internal
    {
        if (minAnswer >= maxAnswer) revert InvalidRange();
        if (heartbeat == 0) revert InvalidRange();
        _feed[feed] = FeedConfig({heartbeat: heartbeat, minAnswer: minAnswer, maxAnswer: maxAnswer});
        emit FeedConfigured(feed, heartbeat, minAnswer, maxAnswer);
    }

    function feedConfig(address feed) external view returns (FeedConfig memory) {
        return _feed[feed];
    }

    /// @notice Read `feed` with full validation. Returns the raw answer and
    ///         the feed's decimals so the integrator can scale.
    function _readChainlink(address feed) internal view returns (int256 answer, uint8 decimals) {
        FeedConfig memory cfg = _feed[feed];
        if (cfg.heartbeat == 0) revert FeedNotConfigured();

        (uint80 roundId, int256 a, , uint256 updatedAt, uint80 answeredIn) =
            IChainlinkAggregator(feed).latestRoundData();

        if (answeredIn < roundId) revert IncompleteRound();
        if (updatedAt == 0) revert IncompleteRound();

        uint256 deadline = updatedAt + cfg.heartbeat;
        if (block.timestamp > deadline) revert StaleAnswer(updatedAt, deadline);

        if (a <= cfg.minAnswer || a >= cfg.maxAnswer) {
            revert AnswerOutOfRange(a, cfg.minAnswer, cfg.maxAnswer);
        }

        answer = a;
        decimals = IChainlinkAggregator(feed).decimals();
    }
}
