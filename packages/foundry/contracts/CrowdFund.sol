// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./FundingRecipient.sol";

contract CrowdFund {

    // ── State variables ────────────────────────────────────

    FundingRecipient public fundingRecipient;

    mapping(address => uint256) public balances;

    bool public openToWithdraw;

    uint256 public deadline = block.timestamp + 2 hours;
    uint256 public constant threshold = 1 ether;

    // ── Events ─────────────────────────────────────────────

    event Contribution(address, uint256);

    // ── Errors ─────────────────────────────────────────────

    error NotOpenToWithdraw();
    error WithdrawTransferFailed(address to, uint256 amount);
    error TooEarly(uint256 deadline, uint256 currentTimestamp);

    // ── Constructor ────────────────────────────────────────

    constructor(address payable _fundingRecipient) {
        fundingRecipient = FundingRecipient(_fundingRecipient);
    }

    // ── Functions ──────────────────────────────────────────

    function contribute() public payable {
        balances[msg.sender] += msg.value;
        emit Contribution(msg.sender, msg.value);
    }

    function withdraw() public {
        if (!openToWithdraw) revert NotOpenToWithdraw();

        uint256 amount = balances[msg.sender];
        balances[msg.sender] = 0;

        (bool ok, ) = msg.sender.call{ value: amount }("");
        if (!ok) revert WithdrawTransferFailed(msg.sender, amount);
    }

    function execute() public {
        if (block.timestamp < deadline) revert TooEarly(deadline, block.timestamp);

        if (address(this).balance >= threshold) {
            fundingRecipient.complete{ value: address(this).balance }();
        } else {
            openToWithdraw = true;
        }
    }

    function timeLeft() public view returns (uint256) {
        if (block.timestamp >= deadline) return 0;
        return deadline - block.timestamp;
    }
        receive() external payable {
        contribute();
    }
}