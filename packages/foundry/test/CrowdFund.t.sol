// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../contracts/CrowdFund.sol";
import "../contracts/FundingRecipient.sol";

contract CrowdFundTest is Test {
    CrowdFund crowdFund;
    FundingRecipient fundingRecipient;

    address alice = address(0x1);
    address bob = address(0x2);

    function setUp() public {
        fundingRecipient = new FundingRecipient();
        crowdFund = new CrowdFund(payable(address(fundingRecipient)));
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    // ── Checkpoint 1 ──────────────────────────────────────

    function test_Checkpoint1_ContributeUpdatesBalance() public {
        vm.prank(alice);
        crowdFund.contribute{value: 1 ether}();
        assertEq(crowdFund.balances(alice), 1 ether);
    }

    function test_Checkpoint1_ContributeUpdatesContractBalance() public {
        vm.prank(alice);
        crowdFund.contribute{value: 1 ether}();
        assertEq(address(crowdFund).balance, 1 ether);
    }

    function test_Checkpoint1_EmitsEvent() public {
        vm.prank(alice);
        vm.expectEmit(false, false, false, true);
        emit CrowdFund.Contribution(alice, 1 ether);
        crowdFund.contribute{value: 1 ether}();
    }

    // ── Checkpoint 2 ──────────────────────────────────────

    function test_Checkpoint2_WithdrawFailsWhenNotOpen() public {
        vm.prank(alice);
        crowdFund.contribute{value: 1 ether}();
        vm.prank(alice);
        vm.expectRevert(CrowdFund.NotOpenToWithdraw.selector);
        crowdFund.withdraw();
    }

    function test_Checkpoint2_WithdrawSucceeds() public {
        vm.prank(alice);
        crowdFund.contribute{value: 0.5 ether}();
        vm.warp(block.timestamp + 31);
        crowdFund.execute();

        uint256 before = alice.balance;
        vm.prank(alice);
        crowdFund.withdraw();
        assertEq(alice.balance, before + 0.5 ether);
    }

    function test_Checkpoint2_CannotWithdrawTwice() public {
        vm.prank(alice);
        crowdFund.contribute{value: 0.5 ether}();
        vm.warp(block.timestamp + 31);
        crowdFund.execute();

        vm.prank(alice);
        crowdFund.withdraw();
        vm.prank(alice);
        crowdFund.withdraw(); // second withdraw should send 0, not revert
        assertEq(crowdFund.balances(alice), 0);
    }

    // ── Checkpoint 3 ──────────────────────────────────────

    function test_Checkpoint3_ExecuteTooEarly() public {
        vm.expectRevert();
        crowdFund.execute();
    }

    function test_Checkpoint3_ExecuteSuccessPath() public {
        vm.prank(alice);
        crowdFund.contribute{value: 1 ether}();
        vm.warp(block.timestamp + 31);
        crowdFund.execute();
        assertTrue(fundingRecipient.completed());
    }

    function test_Checkpoint3_ExecuteFailurePath() public {
        vm.prank(alice);
        crowdFund.contribute{value: 0.5 ether}();
        vm.warp(block.timestamp + 31);
        crowdFund.execute();
        assertTrue(crowdFund.openToWithdraw());
    }

    function test_Checkpoint3_TimeLeft() public {
        assertTrue(crowdFund.timeLeft() > 0);
        vm.warp(block.timestamp + 31);
        assertEq(crowdFund.timeLeft(), 0);
    }

    // ── Checkpoint 4 ──────────────────────────────────────

    function test_Checkpoint4_ReceiveCallsContribute() public {
        vm.prank(alice);
        (bool ok, ) = address(crowdFund).call{value: 1 ether}("");
        assertTrue(ok);
        assertEq(crowdFund.balances(alice), 1 ether);
    }
}