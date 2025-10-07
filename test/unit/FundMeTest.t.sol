// SPDX-License-Identifier: SEE LICENSE IN LICENSE
pragma solidity ^0.8.18;

import {FundMe} from "../../src/FundMe.sol";
import {DeployFundMe} from "../../script/DeployFundMe.s.sol";
// we can import Test console from forge-std/Test.sol
import {Test, console} from "forge-std/Test.sol";

contract FundMeTest is Test {
    FundMe fundMe;

    uint256 constant SEND_ETH = 0.1 ether; // decimals not works in solidity but 0.1 ether will be converted 1e17
    uint256 constant STARTING_BALANCE = 10 ether;
    uint256 constant GAS_PRICE = 1;

    // making a fake address to use in foundry only and test only also
    // part of forge-std
    //      variable name   fake address
    // use variable in space of address like vm.prank(USER) // the next trx. will be sent by USER or vm.prank(fundMe.getOwner())
    // use vm.deal(USER, STARTING_BALANCE) in run() to give usera starting bal
    address USER = makeAddr("user");

    // runs first then other func will run
    function setUp() external {
        // fundMe = new FundMe(0x694AA1769357215DE4FAC081bf1f309aDC325306);
        DeployFundMe deployFundMe = new DeployFundMe();
        fundMe = deployFundMe.run();
        vm.deal(USER, STARTING_BALANCE);
    }

    function testMinimumDollarIsFive() public view {
        // assertEq(a, b) a = b  // assert(a == b)
        assertEq(fundMe.MINIMUM_USD(), 5e18);
    }

    function testOwnerIsMsgSender() public view {
        // if we deploy through test
        // msg.sender will fail bcz. FundMeTest is deploying the FundMe contract
        // if we deploy through script then vm.startBroadcasting() will make msg.sender as owner
        assertEq(fundMe.getOwner(), msg.sender);
        // assertEq(fundMe.i_owner(), address(this));
    }

    function testPriceFeedVersionIsAccurate() public view {
        // we cant test it on anvil we have to use a real testnet
        // we can simulate it through forked test using a rpcUrl
        uint256 version = fundMe.getVersion();
        assert(version == 4); // 4 for sepolia 6 for mainnet
    }

    function testFundFailsWithoutEnoughETH() public {
        // pass it revert or fail
        vm.expectRevert();
        // always fail bcz. statement is true
        // uint256 cat = 1;
        // send value is 0 < 5 so test pass as funding not possible
        fundMe.fund();
    }

    modifier funded() {
        vm.prank(USER);
        fundMe.fund{value: SEND_ETH}();
        _;
    }

    function testFundUpdatesFundedDataStructure() public funded {
        // funded
        uint256 amountFunded = fundMe.getAddressToAmountFunded(USER);
        assert(amountFunded == SEND_ETH);
    }

    function testAddsFunderToArrayOfFunders() public funded {
        // funded
        address funder = fundMe.getFunder(0);
        assert(funder == USER);
    }

    function testOnlyOwnerCanWithdraw() public funded {
        // funded
        vm.prank(USER);
        vm.expectRevert();
        fundMe.withdraw();
    }

    function testWithdrawWithASingleFunder() public funded {
        // funded

        // Arrange
        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act

        // how to calculate gas used
        // uint256 gasStart = gasleft(); // gasleft() gas avalable at that time
        // vm.txGasPrice(GAS_PRICE);     // pretends to have a gas cost (anvil have set to 0 gas cost)

        vm.prank(fundMe.getOwner());
        fundMe.withdraw();

        // uint256 gasEnd = gasleft();   // gasleft() gas avalable at that time
        // uint256 gasUsed = (gasStart - gasEnd) * tx.gasprice; // tx.gasprice not a func a property
        // console.log(gasUsed);

        // Assert
        uint256 endingOwnerBalance = fundMe.getOwner().balance;
        uint256 endingFundMeBalance = address(fundMe).balance;
        assertEq(endingFundMeBalance, 0);
        assertEq(endingOwnerBalance, startingOwnerBalance + startingFundMeBalance);
    }

    function testWithdrawFromMultipleFunders() public funded {
        // funded

        // Arrange
        uint160 numberOfFunders = 10; // we use uint160 whwn we have to ganarate address from no bcz. uint160 has same bits code as an address
        uint160 startingFunderIndex = 1; // we start from 1 bcz. some times 0 address gets rverted
            // uint160
        for (uint160 i = startingFunderIndex; i < numberOfFunders; i++) {
            hoax(address(i), STARTING_BALANCE); // its do both genarating address and funding that address
            fundMe.fund{value: SEND_ETH}();
        }

        uint256 startingOwnerBalance = fundMe.getOwner().balance;
        uint256 startingFundMeBalance = address(fundMe).balance;

        // Act
        vm.startPrank(fundMe.getOwner());
        fundMe.withdraw();
        vm.stopPrank();

        // Assert
        assertEq(address(fundMe).balance, 0);
        assertEq(fundMe.getOwner().balance, startingOwnerBalance + startingFundMeBalance);
    }
}

// use foundry website to get all the cheats for testing

// chainlink-brownie-contracts
// visit github repo to install. it have all the packages we need to use inside lib.

// to run test use command
// forge test
// forge test --vv // to view in detail like console

// unit test
// forge test --match-test testFunctionName -vvv // to run specific test // -mt

// integration test
// forge test // but like testing munltiple contracts working togather getVersion() calls from another contract

// forced test
// test in a simulated environment // we use a rpc url to fork from mainnet or testnet
// we can use alchemy, infura, quiknode etc.
// forge test --fork-url <RPC_URL>
// forge test --mt testName -vvvv --fork-url $SEPOLIA_RPC_URL // to run specific test in a forked env.
// free SEPOLIA_RPC_URL = https://ethereum-sepolia-rpc.publicnode.com
// https://ethereum-sepolia-rpc.publicnode.com https://ethereum-sepolia.blockpi.network/v1/rpc/public https://endpoints.omniatech.io/v1/eth/sepolia/public
// free MAINNET_RPC_URL = https://ethereum.publicnode.com https://rpc.ankr.com/eth
// https://eth.llamarpc.com https://cloudflare-eth.com https://mainnet.blockpi.network/v1/rpc/public https://endpoints.omniatech.io/v1/eth/mainnet/public

// Staging test
// test on a real environment testnet or mainnet

// forge coverage // to check how much of our code is covered by test cases
// forge coverage --fork-url <RPC_URL>

// chisel
// type chisel then !help on bash
// now we can write solidity in terminal

// gas optimition
// forge snapshot --mt testName
// it will create a file named .gas-snapshot (gas cost for that perticular function is there)
// there is a gas calculation example in this contract

// data structures (vidio 20 (Foundry FundMe))
// data slots lookks like a arr or sl no. start from index 0
// all of storage variable stores threre is a 32 byte codes like 0x000...1
// all primitive storage variable without contant and immutable take 1 slot
// arr take 1 slot where its saves all its indxes not data in its indexs data in indexs save in another format
// mapping take one blank slot
// immutable and constant don't take storage slot bcz. they are part of contracts byte code
// why string have memory keyword?
// ans:
// varable inside function stores in its own memory its store till only in fuction run time
// forge inspect FundMe storageLayout
// see written slot name and name that saved in that slot
// ╭-------------------------+--------------------------------+------+--------+-------+-----------------------╮
// | Name                    | Type                           | Slot | Offset | Bytes | Contract              |
// +==========================================================================================================+
// | s_priceFeed             | contract AggregatorV3Interface | 0    | 0      | 20    | src/FundMe.sol:FundMe |
// |-------------------------+--------------------------------+------+--------+-------+-----------------------|
// | s_funders               | address[]                      | 1    | 0      | 32    | src/FundMe.sol:FundMe |
// |-------------------------+--------------------------------+------+--------+-------+-----------------------|
// | s_addressToAmountFunded | mapping(address => uint256)    | 2    | 0      | 32    | src/FundMe.sol:FundMe |
// ╰-------------------------+--------------------------------+------+--------+-------+-----------------------╯
// cast storage cotractAddress storageSlotIndex      // will ger hex value at that storage slot
// 0x0000000000000000000000000000000000000000000000000000000000000000
// cast to-dec hexValue  // covrt it to dec
// cast storage cotractAddress  // will get all if connected to etherscan basically not work with anvil chain

// reading or storing a storage variable cort way more gas than reading or storing a memory variable

// Makefile
// Foundry FundMe (video 24)

// automatic verification of smart contract on etherscan (Foundry FundMe (video 24))
