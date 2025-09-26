/* 实现一个带有代理功能的投票的智能合约。

## 思路

为了支持投票，我们首先要有进行投票的提案，每个提案都会有名字和投票的计数。针对每个投票者，我们可以设置它是否进行了投票，以及投票给谁。

难点在于如何设计代理机制，我们可以给一个人指定一个代理人。但是这里有一个陷阱，因为这个代理人可能也设置了另一个代理人，因此我们需要不断地找到最初的代理人。

如果我们能够在系统中不断的更新代理人和投票，那么情况会变得更加复杂，这里我们首先是实现一个设置后不会更新的情况。

谁能够管理投票者呢？我们需要设置一个主席来管理整个投票者的状态。

于是整个流程如下：

- 基于一系列的提案创建一个投票的智能合约
- 主席可以添加多个投票人
- 每个投票人可以自己投票，或者让他人代理自己
- 我们可以统计当前最高票的提案 
*/

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.16;

contract Ballot {
    //投票人
    struct voter {
        uint weight;
        bool voted; //是否投票
        address delegate; //代理人
        uint vote; //投票编号
    }
    //从地址到投票人的映射
    mapping(address => voter) public voters;
    //提案
    struct proposal {
        uint id;
        bytes proposalName;
        uint voteCount;
    }
    //id计数器
    uint private nextProposalId = 0;
    //一组提案
    proposal[] public proposals;
    //定义一个主席
    address public chairperson;

    //基于一组提案，构造投票函数
    constructor(bytes[] memory _proposalName) {
        //确定主席
        chairperson = msg.sender;
        voters[chairperson].weight = 1;

        for (uint i = 0; i < _proposalName.length; i++) {
            proposals.push(
                proposal({
                    id: nextProposalId++,
                    proposalName: _proposalName[i],
                    voteCount: 0
                })
            );
        }
    }

    //主席给予投票权利
    function giveVote(address _voter) public {
        //验证身份
        require(chairperson == msg.sender, "only chairperson");
        //验证是否投过票
        require(!voters[_voter].voted, "already");
        //验证投票权重是否是0
        require(voters[_voter].weight == 0, "failed");

        //给予投票权利
        voters[_voter].weight = 1;
    }

    //代理
    function delegate(address _to) public {
        //获取请求人数据
        voter storage sender = voters[msg.sender];
        require(!sender.voted); //判断请求人是否投过票
        require(_to != msg.sender, "can not self"); //不能成为自己的代理人

        address currentDelegate = _to;
        uint maxDepth = 20;
        uint depth = 0;
        //找到最初的代理人，因为代理人也可能让别人代理
        while (voters[currentDelegate].delegate != address(0)) {
            currentDelegate = voters[currentDelegate].delegate;
            depth++;

            require(depth < maxDepth);
            require(currentDelegate != msg.sender);
        }
        //更新请求人信息
        sender.voted = true;
        sender.delegate = currentDelegate;

        //获取最初代理人信息
        voter storage finalDelegate = voters[currentDelegate];
        if (finalDelegate.voted) {
            //如果投了票
            proposals[finalDelegate.vote].voteCount += sender.weight;
        } else {
            finalDelegate.weight += sender.weight;
        }
    }

    //投票
    function vote(uint _proposal) public {
        voter storage sender = voters[msg.sender];
        require(!sender.voted, "already");
        //改变状态
        sender.voted = true;
        sender.vote = _proposal;
        //增加票数
        proposals[_proposal].voteCount += sender.weight;
    }

    function winnerName() public view returns (bytes memory name) {
        uint maxCount = 0;
        uint index; //最终提案的下标
        for (uint i = 0; i < proposals.length; i++) {
            if (maxCount < proposals[i].voteCount) {
                maxCount = proposals[i].voteCount;
                index = i;
            }
        }
        return proposals[index].proposalName;
    }
}
