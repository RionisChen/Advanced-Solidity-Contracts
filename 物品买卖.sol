/* 
实现一个买卖物品的安全协议。

## 思路

整个逻辑如下
- 卖家执行purchase的构造函数，设置一个偶数的价值
- 卖家执行购买，需要支付同样的一个价值
- 卖家发货
- 买家确认收到货，将双方的押金返回 
*/
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

contract purchase {
    uint value;
    address buyer;
    address seller;
    enum State {
        created,
        locked,
        inactive
    }
    State state;

    //记录回退金额
    mapping(address => uint) public pendingwithdraws;

    event CreatePurchase(address seller, uint value); //创建交易事件
    event AbortPurchase(); //创建终止事件

    //创建交易
    constructor() payable {
        seller = payable(msg.sender);
        value = msg.value / 2;
        require(msg.value == (value * 2));
        state = State.created;
        emit CreatePurchase(seller, value);
    }

    modifier onlyBuyer() {
        require(msg.sender == buyer);
        _;
    }
    modifier onlySeller() {
        require(msg.sender == seller);
        _;
    }
    modifier inState(State _state) {
        require(state == _state);
        _;
    }
    modifier condition(bool _condition) {
        require(_condition);
        _;
    }

    //终止交易
    function abort() public onlySeller inState(State.created) {
        state = State.inactive;
        pendingwithdraws[seller] = address(this).balance;
        emit AbortPurchase();
    }

    //买家确认交易
    function comfirmPurchase()
        public
        payable
        onlyBuyer
        inState(State.created)
        condition(msg.value == (2 * value))
    {
        state = State.locked;
        buyer = msg.sender;
    }

    //买家确认收货
    function comfirmRecevied() public onlyBuyer inState(State.locked) {
        state = State.inactive;
        //记录退款金额
        pendingwithdraws[buyer] = value;
        pendingwithdraws[seller] = address(this).balance;
    }

    //退款
    function withdarw() public {
        uint amount = pendingwithdraws[msg.sender];
        require(amount > 0, "no funds");

        pendingwithdraws[msg.sender] = 0;

        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "failed");
    }
}
