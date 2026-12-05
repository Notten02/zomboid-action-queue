---@diagnostic disable: missing-fields
-- Stand-ins for the game objects the queue panel reads: inventory items, recipes, timed actions and the timed action
-- queue. Install the globals inside an insulate() block; busted restores _G afterwards.
--
--   local Fake = require("support/fake_actions")
--   Fake.installGlobals({ ContextMenu_Eat = "Eat" })     -- getTextOrNull, getTexture, instanceof, ISTimedActionQueue
--   local apple = Fake.item("Apple")
--   local eat = Fake.action("ISEatFoodAction", { item = apple })
--   local queue = Fake.queue({ eat, ... })               -- queue.queue[1] has started

local Fake = {}

function Fake.texture(name)
    return { texture = name }
end

function Fake.item(name)
    return { _class = "InventoryItem", getDisplayName = function() return name end,
        getTex = function() return Fake.texture("item:" .. name) end }
end

function Fake.worldItem(item)
    return { _class = "IsoWorldInventoryObject", getItem = function() return item end }
end

function Fake.recipe(name, icon)
    return {
        getTranslationName = function() return name end,
        getIconTexture = function() return icon and Fake.texture("recipe:" .. icon) or nil end,
    }
end

function Fake.action(typeName, fields)
    local action = { Type = typeName, log = {}, valid = true }
    for k, v in pairs(fields or {}) do
        action[k] = v
    end
    function action:forceCancel() self.log[#self.log + 1] = "forceCancel" end
    function action:forceStop() self.log[#self.log + 1] = "forceStop"; if self.onStop then self.onStop() end end
    function action:isValidStart() return self.valid end
    function action:getJobDelta() return self.delta or 0 end
    return action
end

-- A queue with ISTimedActionQueue's list behaviour; the first action counts as started.
function Fake.queue(actions)
    local queue = { queue = {}, adding = false, added = {} }
    for i, a in ipairs(actions) do
        queue.queue[i] = a
    end
    function queue:isCurrentActionAddingOtherActions() return self.adding end
    function queue:removeFromQueue(action)
        for i, a in ipairs(self.queue) do
            if a == action then
                table.remove(self.queue, i)
                return
            end
        end
    end
    function queue:resetQueue()
        for i = 2, #self.queue do
            self.queue[i]:forceCancel()
        end
        for i = #self.queue, 1, -1 do
            table.remove(self.queue, i)
        end
    end
    return queue
end

-- A schedule() that collects functions; tick() runs each pending one once and drops those that return true.
function Fake.scheduler()
    local s = { pending = {} }
    function s.schedule(fn) s.pending[#s.pending + 1] = fn end
    function s.tick()
        for i = #s.pending, 1, -1 do
            if s.pending[i]() then
                table.remove(s.pending, i)
            end
        end
    end
    return s
end

function Fake.installGlobals(texts, currentQueue)
    _G.getTextOrNull = function(key) return texts and texts[key] or nil end
    _G.getTexture = function(path) return Fake.texture(path) end
    _G.instanceof = function(obj, class) return type(obj) == "table" and obj._class == class end
    _G.ISTimedActionQueue = {
        add = function(action)
            local queue = currentQueue()
            queue.queue[#queue.queue + 1] = action
            queue.added[#queue.added + 1] = action
        end,
    }
end

return Fake
