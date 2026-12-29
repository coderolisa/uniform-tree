// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract UniformTree148a is StudioApp {
    constructor(IERC20 gd_, address publisher_) StudioApp(gd_, publisher_) {}

    struct Idea { uint256 id; uint256 from; address author; string text; uint256 loved; uint256 remixes; }
    struct Look { uint256 time; uint256 count; uint256 loved; uint256 earned; uint256 mine; Idea[] ideas; }

    uint256 public loved;
    Idea[] private ideas;
    mapping(address => uint256) public earned;
    mapping(address => uint256) public ideasBy;

    /// from is 0 for a brand new idea, else the number of the idea it grew from.
    function plant(uint256 from, string calldata text) external {
        if (from > ideas.length || ideas.length == 200) revert CheckTheDetails();
        _words(text);
        if (from != 0) ++ideas[from - 1].remixes;
        ideas.push(Idea(ideas.length + 1, from, _msgSender(), text, 0, 0));
        ++ideasBy[_msgSender()];
    }

    function love(uint256 id, uint256 amount) external nonReentrant {
        if (id == 0 || id > ideas.length || ideas[id - 1].author == _msgSender()) revert CheckTheDetails();
        Idea storage idea = ideas[id - 1];
        idea.loved += amount;
        loved += amount;
        uint256 rest = amount;
        if (idea.from != 0) {
            Idea storage parent = ideas[idea.from - 1];
            rest -= amount / 5;
            earned[parent.author] += amount / 5;
            if (parent.from != 0) {
                rest -= amount / 10;
                earned[ideas[parent.from - 1].author] += amount / 10;
            }
        }
        earned[idea.author] += rest;
        _take(amount);
    }

    function collect() external nonReentrant {
        uint256 out = earned[_msgSender()];
        if (out == 0) revert NothingToCollect();
        earned[_msgSender()] = 0;
        _give(_msgSender(), out);
    }

    function look(address user) external view returns (Look memory) { return Look(block.timestamp, ideas.length, loved, earned[user], ideasBy[user], ideas); }
}
