/* 
请实现一个拍卖协议，在该协议中，每个用户可以提交自己的出价。如果有人出价高于当前的最高价，那么我们将会退还之前的最高价的人的金额，然后将新的最高价记录在智能合约中。

## 思路

整个流程如下：
- 我们首先要记录拍卖的基本数据：谁是受益人，什么时候结束
- 我们开启拍卖，一个出价更高的人会替代之前出价最高的人
- 当出现替代时，还要退还之前出价高的人的代币
- 出于安全的考虑，退还过程将由之前用户主动发起 
*/
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

contract SimpleAuction {
    //拍卖参数
    address benificiary; //受益人地址
    uint auctionEndTime; //结束时间
    uint auctionId; //id

    //出价参数
    uint highestAmount;
    address highestBidder;

    //退款
    mapping(address => uint) pendingreturns;

    //拍卖状态
    bool ended;

    //创建拍卖事件
    event createAuctionEvent(
        uint auctionId,
        address benificiary,
        uint auctionEnd
    );
    //创建新的出价高事件
    event highsetBid(uint auctionId, address highestBidder, uint highestAmount);
    //创建拍卖结束事件
    event auctionEndEvent(
        uint auctionId,
        address benificiary,
        address highestBidder,
        uint highestAmount
    );

    //创建拍卖 参数为拍卖人和拍卖时长
    function createAuction(address _benificiary, uint _biddingTime) public {
        benificiary = _benificiary;
        auctionEndTime = block.timestamp + _biddingTime;
        ++auctionId;
        emit createAuctionEvent(auctionId, benificiary, auctionEndTime);
    }

    //创建拍卖 无参数,防止被攻击
    function bid() public payable {
        //检查是否到了拍卖截止时间
        require(block.timestamp <= auctionEndTime, "");
        //出价低，交易被撤回
        require(msg.value < highestAmount, "");
        //出价高
        //记录退款之前bid并且跳过第一次报价
        if (highestAmount != 0) {
            pendingreturns[highestBidder] += highestAmount;
        }
        //记录新的bid
        highestAmount = msg.value;
        highestBidder = msg.sender;

        emit highsetBid(auctionId, highestBidder, highestAmount);
    }

    //退款
    function withdraw() public {
        uint amount = pendingreturns[msg.sender];
        require(amount > 0, "No funds");

        pendingreturns[msg.sender] = 0;
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "Transfer failed");
    }

    //拍卖结束
    function auctionEnd() public {
        //1.检查状态
        require(block.timestamp > auctionEndTime, "");
        require(!ended, "");

        //2.修改状态
        ended = true;
        emit auctionEndEvent(
            auctionId,
            benificiary,
            highestBidder,
            highestAmount
        );

        //转账给benificiary
        uint amount = highestAmount;
        (bool success, ) = benificiary.call{value: amount}("");
        require(success, "Transfer failed");

        //3.合约交互
    }
}
