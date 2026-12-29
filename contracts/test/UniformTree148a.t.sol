// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {UniformTree148a} from "../UniformTree148a.sol";

contract UniformTree148aTest is Test, PaymentObserver {
    CallbackDollar private gd;
    UniformTree148a private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new UniformTree148a(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        app.plant(0, "Seed");
        guest.exec(address(app), abi.encodeCall(app.plant, (1, "Remix")));
    }

    function testExploitUnauthorizedCall() public {
        app.love(2, 100 ether);
        expectRevert(another, address(app), abi.encodeCall(app.collect, ()), "a stranger earned nothing");
        expectRevert(guest, address(app), abi.encodeCall(app.love, (2, 1 ether)), "nobody loves their own idea");
        assertEq(app.earned(address(guest)), 80 ether, "the writer keeps the rest");
        assertEq(app.earned(address(this)), 20 ether, "the parent idea earns too");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.love(2, 100 ether);
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.loved(), 100 ether, "loved once");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.love(2, 100 ether) {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
