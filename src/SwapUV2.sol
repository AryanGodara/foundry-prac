// SPDX-License-Identifier: MIT
pragma solidity ^0.8.30;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(
        address from,
        address to,
        uint256 amount
    ) external returns (bool);
    function balanceOf(address account) external returns (uint256);
}

contract SimpleUV2AMM {
    address public token0;
    address public token1;

    // Reserves
    uint256 public reserve0;
    uint256 public reserve1;

    constructor(address _token0, address _token1) {
        token0 = _token0;
        token1 = _token1;

        // Adding mock liquidity
        reserve0 = 100 ether;
        reserve1 = 100 ether;
    }

    function swap(
        uint amountIn,
        address tokenIn,
        address tokenOut
        // uint256 mintAmountOut,
        // uint256 deadline,
    ) external returns (uint amountOut) {
        require(amountIn > 0, "Amount in must be greater than 0");

        require(
            (tokenIn == token0 && tokenOut == token1) ||
                (tokenIn == token1 && tokenOut == token0),
            "Invalid token in or token out is invalid"
        );

        uint256 reserveIn;
        uint256 reserveOut;

        if (tokenIn == token0) {
            reserveIn = reserve0;
            reserveOut = reserve1;
        } else {
            reserveIn = reserve1;
            reserveOut = reserve0;
        }

        require(
            reserveIn > 0 && reserveOut > 0,
            "Reserves are not initialized"
        );

        // 0.3 % fee , 30 bp
        // we'll take this fee from input, amountInWithFee = amountIn * 997/1000
        // amountIn = amountInWithFee * 1000/997

        uint256 amountInWithFee = amountIn * 997;
        uint256 numerator = amountInWithFee * reserveOut;
        uint denominator = (reserveIn * 1000) + amountInWithFee;

        amountOut = numerator / denominator;

        /*
        amountOut = amountInWithFee * reserveOut / ( reserveIn + amountInWithFee ) 
         */

        require(amountOut > 0, "insufficient amount out");
        require(amountOut < reserveOut, "insufficient liquidity in the pool");

        if (token0 == tokenIn) {
            reserve0 = reserveIn + amountIn;
            reserve1 = reserveOut - amountOut;
        } else {
            reserve1 = reserveIn + amountIn;
            reserve0 = reserveOut - amountOut;
        }

        require(
            reserve0 * reserve1 >= reserveIn * reserveOut,
            "constant product invariant for the AMM"
        ); // r0' * r1' (k') >= r0 * r1 (k)
    }
}
