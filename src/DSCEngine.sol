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
///////////////////////
//////Imports//////////
//////////////////////

import {DecentralizedStableCoin} from "./DecentralizedStableCoin.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AggregatorV3Interface} from "chainlink-brownie-contracts/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

/*
*@title DSC Engine
*@author Dheeraj Shah
*@This system is desigened to minimal as possible, and have token maintained
a stable token == $1
*@collateral Exogeneous BTC or ETH
*@peg USD
*@It is similar to DAI if DAI has no governance and no fees,  was only backed
by WBTC and WETH
*
*Our DSC system should always be overcollateralized. At no point should the 
value of all collateral <= the backed value of all DSC. 
coin.
*
*@notice This contract is the core of the DSC system. It handles all the logic for
minting and redeeming DSC, as well as depositing and withdrawing collateral.
*@notice This contract is very loosely based on the MakerDAO DSS (DAI Stablecoin System
*/
contract DSCEngine is ReentrancyGuard {
    
    ///////////////////////
    //////ERRORS//////////
    //////////////////////
    error DSCEngine__MintFailed();
    error DSCEngine__NedsMoreThanZero();
    error DSCEngine__TokenAddressesAndPriceFeedAddressesMustBeSameLength();
    error DSCEngine__TransferFaild();
    error DSCEngine__BreaksHealthFactor(uint256 healthFactor);
    
    ///////////////////////
    //////Modifiers////////
    //////////////////////
    event CollateralDeposited (address indexed user, address indexed tokenCollateralAddress, uint256 amountCollateral);
    
    ///////////////////////
    //////Modifiers////////
    //////////////////////
    modifier moreThanZero(uint256 amount) {
        if (amount == 0) {
            revert DSCEngine__NedsMoreThanZero();
        }
        _;
    }

    modifier isAllowedToken(address token) {
        if (s_priceFeeds[token] == address(0)) {
            revert DSCEngine__NedsMoreThanZero();
        }
        _;
    }
    
    //////////////////////////////
    //////State variable//////////
    /////////////////////////////
    uint256 private constant MIN_HEALTH_FACTOR = 1;
    uint256 private constant LIQUIDATION_PRECISION = 100;
    uint256 private constant LIQUIDATION_THRESHOLD = 50; // 200% overcollateralized
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10;
    uint256 private constant PRECISION = 1e18;
    mapping(address token => address priceFeed) private s_priceFeeds;
    mapping(address user => mapping(address token => uint256 amount)) private s_collateralDeposited;
    mapping(address user => uint256 amountDscMinted) private s_dscMinted;
    DecentralizedStableCoin private immutable i_dsc;
    address[] private s_collateralTokens;

    
    /*
    *@pram tokenCollateralAddress The address of the token to deposit as collateral
    *@pram amountCollateral The amount of collateral to deposit
    */
    
    //////////////////////////////
    /////////Function////////////
    /////////////////////////////
    constructor(address[] memory tokenAddresses, address[] memory priceFeedsAddresses, address dscAddress) {
        if (tokenAddresses.length != priceFeedsAddresses.length) {
            revert DSCEngine__TokenAddressesAndPriceFeedAddressesMustBeSameLength();
        }
        for (uint i = 0; i < tokenAddresses.length; i++) {
            s_priceFeeds[tokenAddresses[i]] = priceFeedsAddresses[i];
            s_collateralTokens.push(tokenAddresses[i]);
        }
        i_dsc = DecentralizedStableCoin(dscAddress);
    }

    //////////////////////////////
    ////External Function////////
    /////////////////////////////
    function depositCollateralAndMintDSC(address tokenCollateralAddress, uint256 amountCollateral)
        external
        moreThanZero(amountCollateral)
        isAllowedToken(tokenCollateralAddress)
        nonReentrant
    {
        s_collateralDeposited[msg.sender][tokenCollateralAddress] += amountCollateral;
        emit CollateralDeposited (msg.sender, tokenCollateralAddress, amountCollateral);
        bool success = IERC20(tokenCollateralAddress).transferFrom(msg.sender, address(this), amountCollateral);
        if (!success) {
            revert DSCEngine__TransferFaild();
        }
    }   

    function depositCollateral() external {}

    function redeemCollateralForDSC() external {}

    function redeemCollateral() external {}

    function mintDSC(uint256 amountDscToMint ) external moreThanZero(amountDscToMint) nonReentrant
    {
        s_dscMinted[msg.sender] += amountDscToMint;
        _revertIfHealthFactorIsBroken(msg.sender);
        bool minted = i_dsc.mint(msg.sender, amountDscToMint);
        if (!minted) {
            revert DSCEngine__MintFailed();
        }
    }

    function burnDSC() external {}

    function liquidate() external {}

    function getHelthFactor() external view {}

    ////////////////////////////////////////////
    ////private & Internal view Function ////////
    ////////////////////////////////////////////
    function _getAccountInformation(address user) private view returns (uint256 totalDscMinted, uint256 CollateralValueInUsd){
        totalDscMinted = s_dscMinted[user];
        CollateralValueInUsd = getAccountCollateralValueInUsd(user);
    }
    function _healthFactor(address user) private view returns (uint256){
        
        (uint256 totalDscMinted, uint256 totalCollateralValueInUsd) = _getAccountInformation(user);
        uint256 collateralAdjustedForThreshold = (totalCollateralValueInUsd * LIQUIDATION_THRESHOLD)/ LIQUIDATION_PRECISION;
        return (collateralAdjustedForThreshold * PRECISION) / totalDscMinted;
        //return (collateralValueInUsd / totalDscMinted);
    }
    function _revertIfHealthFactorIsBroken(address user) internal view{
        uint256 userHealthFactor = _healthFactor(user);

        if (userHealthFactor < MIN_HEALTH_FACTOR) {
            revert DSCEngine__BreaksHealthFactor(userHealthFactor);
        }

    }
    ////////////////////////////////////////////
    ////public and external view Function ////////
    ////////////////////////////////////////////
    function getAccountCollateralValueInUsd(address user) public view returns (uint256 totalCollateralValueInUsd){
        for(uint256 i = 0; i < s_collateralTokens.length; i++) {
            address token = s_collateralTokens[i];
            uint256 amount = s_collateralDeposited[user][token];
            totalCollateralValueInUsd += getUsdvalue(token, amount);
        }
    }

    function getUsdvalue(address token, uint256 amount) public view returns (uint256){
        AggregatorV3Interface priceFeed = AggregatorV3Interface(s_priceFeeds[token]);
        (,int256 price,,,) = priceFeed.latestRoundData();
        return((uint256(price) * ADDITIONAL_FEED_PRECISION) * amount) / PRECISION;
    }
}

