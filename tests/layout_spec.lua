-- Slot positions and hit-testing for the icon row.
local Layout = require("ActionQueueDisplay/AQD_Layout")

describe("Layout", function()
    it("shows nothing for an empty queue", function()
        assert.is_nil(Layout.compute(0))
    end)

    it("puts the running action first and larger, queued ones after it bottom-aligned", function()
        local l = Layout.compute(3)
        assert.are.equal(3, #l.slots)
        local first, second, third = l.slots[1], l.slots[2], l.slots[3]
        assert.are.equal(1, first.index)
        assert.are.equal(Layout.CURRENT, first.w)
        assert.are.equal(Layout.QUEUED, second.w)
        assert.are.equal(first.y + first.h, second.y + second.h)
        assert.is_true(second.x >= first.x + first.w)
        assert.is_true(third.x >= second.x + second.w)
        assert.are.equal(third.x + third.w + Layout.PAD, l.width)
        assert.is_true(l.bar.y >= first.y + first.h)
        assert.is_true(l.height >= l.bar.y + l.bar.h)
    end)

    it("collapses actions past the limit into one +N slot", function()
        local l = Layout.compute(1 + Layout.MAX_QUEUED + 3)
        assert.are.equal(1 + Layout.MAX_QUEUED + 1, #l.slots)
        local last = l.slots[#l.slots]
        assert.are.equal(3, last.more)
        assert.is_nil(last.index)
    end)

    it("finds the slot under a point", function()
        local l = Layout.compute(3)
        local s = l.slots[2]
        assert.are.equal(s, Layout.hit(l, s.x + 1, s.y + 1))
        assert.is_nil(Layout.hit(l, s.x - 1, s.y - 1))
        assert.is_nil(Layout.hit(nil, 1, 1))
    end)
end)
