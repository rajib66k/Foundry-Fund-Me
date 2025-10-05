// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

library PriceConverter {
    function getPrice(AggregatorV3Interface priceFeed) internal view returns (uint256) {
        // address = get from chainlink Website
        // ABI = get from chainlink Github
        AggregatorV3Interface s_priceFeed = AggregatorV3Interface(priceFeed);
        (, int256 price,,,) = s_priceFeed.latestRoundData(); // latestRoundData() is chainlink function
        // we are getting 20000000000 means 2000.0000000
        // 2000.0000000 ## 20000000000 8 digit convering to 18 digit
        return uint256(price * 1e10);
    }

    function getConversionRate(uint256 ethAmount, AggregatorV3Interface priceFeed) internal view returns (uint256) {
        uint256 ethPrice = getPrice(priceFeed);
        // we have to * first not / bcz. in solidity we only count whole no. mens 1/2 = 0, 3/2 = 0
        uint256 ethAmountInUsd = (ethPrice * ethAmount) / 1e18; // (2000 * 1e18) * (1 * 1e18) / 1e18 = 2000 * 1e18
        return ethAmountInUsd;
    }
}
