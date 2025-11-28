// SPDX-License-Identifier: MIT

// This is considered an Exogenous, Decentralized, Anchored (pegged), Crypto Collateralized low volitility coin

// Layout of Contract:
// version
// imports
// interfaces, libraries, contracts
// errors
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// view & pure functions
pragma solidity ^0.8.20;

import { ERC20Burnable, ERC20 } from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import { Ownable } from "@openzeppelin/contracts/access/Ownable.sol";

/*
* @title Decentralized Stable Coin
* @author Dheeraj Shah
* @collateral Exogeneous BTC or ETH
* @peg USD
* @Minting Algorithmically Stable
* @notice This contract is minted or governed by DSC Engine this contract is 
just a ERC implementation of our stable coin 
*/

contract DecentralizedStableCoin is ERC20Burnable, Ownable {
    error DecentralizedStableCoin_AmountMustBeMoreThanZero();
    error DecentralizedStableCoin_BurnAmountExceedsBalance();
    error DecentralizedStableCoin_NotZeroAddress();

    constructor(address owner) ERC20("DecentralizedStableCoin","DSC") Ownable(owner){}

    function burn(uint256 _amount) public override onlyOwner {
     uint256 balance = balanceOf(msg.sender);
     if(_amount <=0){
        revert DecentralizedStableCoin_AmountMustBeMoreThanZero();
     }
     if (balance <_amount){
        revert DecentralizedStableCoin_BurnAmountExceedsBalance();
     }
        super.burn(_amount);
    }
    function mint(address _to, uint256 _amount) external onlyOwner{
        if(_amount <=0){
        revert DecentralizedStableCoin_AmountMustBeMoreThanZero();
        if(_to == address(0)){
            revert DecentralizedStableCoin_NotZeroAddress();
        }
        _mint(_to,_amount);
        }
    }
}
