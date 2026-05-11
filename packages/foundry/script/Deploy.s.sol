// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/FundingRecipient.sol";
import "../contracts/CrowdFund.sol";

contract DeployCrowdFund is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        FundingRecipient fundingRecipient = new FundingRecipient();
        new CrowdFund(payable(address(fundingRecipient)));
    }
}