//SPDX-License-Identifier: No
pragma solidity ^0.8.26;

contract Add{
    uint256 firstNumber = 20;

    function sum(uint256 secondNumber) public view returns(uint256){
        return firstNumber + secondNumber;
    }
}