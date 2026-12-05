-- Cancelling one action from the queue, leaving the others in place.
--
-- A queued action that has not started is taken out of the list and told it was cancelled, which is what vanilla's
-- ISTimedActionQueue:cancelQueue does for unstarted actions.
--
-- The running action is harder: vanilla's ISBaseTimedAction:stop() resets the whole queue. So the actions behind it are
-- taken out first, the running one is stopped, and once it has left the queue the others are added back in order.

local Cancel = {}

-- Ticks to wait for a stopped action to leave the queue before adding the rest back anyway.
Cancel.MAX_WAIT_TICKS = 120

local function safe(fn)
    local ok, value = pcall(fn)
    return ok and value
end

local function dropAll(actions)
    for _, action in ipairs(actions) do
        safe(function() action:forceCancel() end)
    end
end

-- Puts `actions` back on `queue` in order. If the queue is empty the first one starts at once, without the
-- isValidStart check vanilla's addToQueue skips, so it is checked here: when it can no longer start (its item is
-- gone, say) the rest is dropped too, as vanilla does with a queue whose next action is invalid.
function Cancel.readd(queue, actions)
    if #actions == 0 then
        return
    end
    if #queue.queue == 0 and not safe(function() return actions[1]:isValidStart() end) then
        dropAll(actions)
        return
    end
    for _, action in ipairs(actions) do
        ISTimedActionQueue.add(action)
    end
end

-- queue: an ISTimedActionQueue. index: position of the action to cancel (1 = running).
-- schedule(fn): runs fn once per tick until it returns true.
-- Returns true when something was cancelled.
function Cancel.cancel(queue, index, schedule)
    if not queue or not queue.queue then
        return false
    end
    -- Vanilla is inserting actions behind the running one; changing the list now would confuse its counter.
    if safe(function() return queue:isCurrentActionAddingOtherActions() end) then
        return false
    end
    local action = queue.queue[index]
    if not action then
        return false
    end

    if index > 1 then
        queue:removeFromQueue(action)
        safe(function() action:forceCancel() end)
        return true
    end

    local rest = {}
    for i = 2, #queue.queue do
        rest[#rest + 1] = queue.queue[i]
    end
    for i = #queue.queue, 2, -1 do
        table.remove(queue.queue, i)
    end
    safe(function() action:forceStop() end)
    if #rest == 0 then
        return true
    end

    local waited = 0
    schedule(function()
        waited = waited + 1
        if queue.queue[1] == action and waited < Cancel.MAX_WAIT_TICKS then
            return false
        end
        Cancel.readd(queue, rest)
        return true
    end)
    return true
end

return Cancel
