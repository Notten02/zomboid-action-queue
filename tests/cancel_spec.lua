-- Cancelling a single action from the queue.
local Fake = require("support/fake_actions")

insulate("Cancel", function()
    local current
    Fake.installGlobals({}, function() return current end)
    local Cancel = require("ActionQueueDisplay/AQD_Cancel")

    local function setup(n)
        local actions = {}
        for i = 1, n do
            actions[i] = Fake.action("ISAction" .. i)
        end
        current = Fake.queue(actions)
        return current, actions, Fake.scheduler()
    end

    it("removes a queued action and cancels it", function()
        local queue, a, s = setup(3)
        assert.is_true(Cancel.cancel(queue, 2, s.schedule))
        assert.are.same({ a[1], a[3] }, queue.queue)
        assert.are.same({ "forceCancel" }, a[2].log)
        assert.are.equal(0, #s.pending)
    end)

    it("does nothing while vanilla is adding actions", function()
        local queue, a, s = setup(3)
        queue.adding = true
        assert.is_false(Cancel.cancel(queue, 2, s.schedule))
        assert.are.equal(3, #queue.queue)
    end)

    it("does nothing for an index past the end", function()
        local queue, _, s = setup(2)
        assert.is_false(Cancel.cancel(queue, 5, s.schedule))
    end)

    it("stops the running action and puts the rest back once it has left", function()
        local queue, a, s = setup(3)
        local stopped = false
        a[1].onStop = function() stopped = true end
        assert.is_true(Cancel.cancel(queue, 1, s.schedule))
        assert.is_true(stopped)
        -- The rest was taken out before the stop, so vanilla's reset cannot cancel them.
        assert.are.same({ a[1] }, queue.queue)

        s.tick() -- stop has not landed yet: wait
        assert.are.same({ a[1] }, queue.queue)

        queue:resetQueue() -- vanilla stop() runs
        s.tick()
        assert.are.same({ a[2], a[3] }, queue.queue)
        assert.are.same({}, a[2].log)
        assert.are.equal(0, #s.pending)
    end)

    it("drops the rest when the next action can no longer start", function()
        local queue, a, s = setup(3)
        a[2].valid = false
        Cancel.cancel(queue, 1, s.schedule)
        queue:resetQueue()
        s.tick()
        assert.are.same({}, queue.queue)
        assert.are.same({ "forceCancel" }, a[2].log)
        assert.are.same({ "forceCancel" }, a[3].log)
    end)

    it("appends the rest behind the running action if it never stops", function()
        local queue, a, s = setup(2)
        Cancel.cancel(queue, 1, s.schedule)
        for _ = 1, Cancel.MAX_WAIT_TICKS do
            s.tick()
        end
        assert.are.same({ a[1], a[2] }, queue.queue)
        assert.are.equal(0, #s.pending)
    end)
end)
