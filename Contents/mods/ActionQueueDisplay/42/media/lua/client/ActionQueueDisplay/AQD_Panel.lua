-- The queue panel in the bottom-left corner: one icon per queued timed action, the running one larger with a progress
-- bar. Hovering an icon shows the action's name; clicking it cancels that action.
--
-- Only reads ISTimedActionQueue.queues each frame; no vanilla function is replaced.

require "ISUI/ISUIElement"
require "TimedActions/ISTimedActionQueue"

local Describe = require("ActionQueueDisplay/AQD_Describe")
local Layout = require("ActionQueueDisplay/AQD_Layout")
local Cancel = require("ActionQueueDisplay/AQD_Cancel")

local MIN_ACTIONS = 2 -- hidden while only one action runs: the vanilla progress bar covers that
local MARGIN_LEFT = 10
local MARGIN_BOTTOM = 120 -- keeps clear of the multiplayer chat box in the same corner

local FONT = UIFont.Small
local FONT_HGT = getTextManager():getFontHeight(FONT)

local COLORS = {
    background = { r = 0, g = 0, b = 0, a = 0.5 },
    border = { r = 0.4, g = 0.4, b = 0.4, a = 1 },
    slot = { r = 0, g = 0, b = 0, a = 0.6 },
    slotBorder = { r = 0.8, g = 0.8, b = 0.8, a = 0.8 },
    currentBorder = { r = 1, g = 1, b = 1, a = 1 },
    currentFill = { r = 1, g = 1, b = 1, a = 0.08 },
    barBack = { r = 0.15, g = 0.15, b = 0.15, a = 0.9 },
    barFill = { r = 0.3, g = 0.75, b = 0.3, a = 1 },
    cancel = { r = 0.8, g = 0.1, b = 0.1, a = 0.35 },
    text = { r = 1, g = 1, b = 1, a = 1 },
    number = { r = 0.9, g = 0.9, b = 0.9, a = 0.8 },
}

local CANCEL_ICON = "media/ui/inventoryPanes/Button_Close.png"

-- Runs scheduled functions once per tick until each returns true (used to re-queue after stopping the running one).
local pending = {}
local function schedule(fn)
    pending[#pending + 1] = fn
end
local function onTick()
    for i = #pending, 1, -1 do
        local ok, done = pcall(pending[i])
        if not ok or done then
            table.remove(pending, i)
        end
    end
end
Events.OnTick.Add(onTick)

---@class AQD_Panel : ISUIElement
---@field playerNum integer
---@field layout table|nil
---@field queue table|nil
---@field hovered table|nil
AQD_Panel = ISUIElement:derive("AQD_Panel")

---@return AQD_Panel
function AQD_Panel:new(playerNum)
    local o = ISUIElement.new(self, 0, 0, 0, 0) ---@cast o AQD_Panel
    o.playerNum = playerNum
    o.layout = nil
    o.queue = nil
    o.hovered = nil
    return o
end

local function jobDelta(action)
    if not action or not action.action then
        return 0
    end
    local ok, delta = pcall(function() return action:getJobDelta() end)
    if not ok or type(delta) ~= "number" then
        return 0
    end
    return math.max(0, math.min(1, delta))
end

function AQD_Panel:refresh()
    local player = getSpecificPlayer(self.playerNum)
    local queue = player and not player:isDead() and ISTimedActionQueue.queues[player] or nil
    local count = queue and #queue.queue or 0
    if count < MIN_ACTIONS then
        self.queue = nil
        self.layout = nil
        self.hovered = nil
        if self.width ~= 0 then
            self:setWidth(0)
            self:setHeight(0)
        end
        return
    end
    self.queue = queue
    self.layout = Layout.compute(count)
    self:setWidth(self.layout.width)
    self:setHeight(self.layout.height)
    self:setX(MARGIN_LEFT)
    self:setY(getCore():getScreenHeight() - self.layout.height - MARGIN_BOTTOM)
    if self:isMouseOver() then
        self.hovered = Layout.hit(self.layout, self:getMouseX(), self:getMouseY())
    else
        self.hovered = nil
    end
end

function AQD_Panel:prerender()
    self:refresh()
    if not self.layout then
        return
    end
    local c = COLORS
    self:drawRect(0, 0, self.width, self.height, c.background.a, c.background.r, c.background.g, c.background.b)
    self:drawRectBorder(0, 0, self.width, self.height, c.border.a, c.border.r, c.border.g, c.border.b)
end

function AQD_Panel:drawSlot(slot, action)
    local c = COLORS
    local current = slot.index == 1
    self:drawRect(slot.x, slot.y, slot.w, slot.h, c.slot.a, c.slot.r, c.slot.g, c.slot.b)
    if current then
        self:drawRect(slot.x, slot.y, slot.w, slot.h, c.currentFill.a, c.currentFill.r, c.currentFill.g,
            c.currentFill.b)
    end

    if slot.more then
        local text = "+" .. tostring(slot.more)
        self:drawTextCentre(text, slot.x + slot.w / 2, slot.y + (slot.h - FONT_HGT) / 2, c.text.r, c.text.g,
            c.text.b, c.text.a, FONT)
    else
        local tex = Describe.texture(action)
        if tex then
            local inset = current and 6 or 4
            self:drawTextureScaledAspect(tex, slot.x + inset, slot.y + inset, slot.w - inset * 2, slot.h - inset * 2,
                1, 1, 1, 1)
        end
        self:drawText(tostring(slot.index), slot.x + 2, slot.y, c.number.r, c.number.g, c.number.b, c.number.a, FONT)
    end

    local border = current and c.currentBorder or c.slotBorder
    self:drawRectBorder(slot.x, slot.y, slot.w, slot.h, border.a, border.r, border.g, border.b)

    if self.hovered == slot and slot.index then
        self:drawRect(slot.x, slot.y, slot.w, slot.h, c.cancel.a, c.cancel.r, c.cancel.g, c.cancel.b)
        local x = getTexture(CANCEL_ICON)
        if x then
            self:drawTextureScaledAspect(x, slot.x + slot.w - 14, slot.y + 2, 12, 12, 1, 1, 1, 1)
        end
    end
end

function AQD_Panel:drawTooltip(slot, action)
    local c = COLORS
    local text = Describe.label(action)
    local w = getTextManager():MeasureStringX(FONT, text) + 8
    local h = FONT_HGT + 2
    local x = math.max(0, slot.x + slot.w / 2 - w / 2)
    local y = -h - 2
    self:drawRect(x, y, w, h, 0.8, 0, 0, 0)
    self:drawRectBorder(x, y, w, h, c.border.a, c.border.r, c.border.g, c.border.b)
    self:drawText(text, x + 4, y + 1, c.text.r, c.text.g, c.text.b, c.text.a, FONT)
end

function AQD_Panel:render()
    local layout = self.layout
    if not layout then
        return
    end
    local list = self.queue.queue
    for _, slot in ipairs(layout.slots) do
        self:drawSlot(slot, slot.index and list[slot.index])
    end

    local c = COLORS
    local bar = layout.bar
    self:drawRect(bar.x, bar.y, bar.w, bar.h, c.barBack.a, c.barBack.r, c.barBack.g, c.barBack.b)
    local fill = math.floor(bar.w * jobDelta(list[1]))
    if fill > 0 then
        self:drawRect(bar.x, bar.y, fill, bar.h, c.barFill.a, c.barFill.r, c.barFill.g, c.barFill.b)
    end

    local hovered = self.hovered
    if hovered and hovered.index and list[hovered.index] then
        self:drawTooltip(hovered, list[hovered.index])
    end
end

function AQD_Panel:onMouseDown(x, y)
    local slot = Layout.hit(self.layout, x, y)
    if slot and slot.index and self.queue then
        Cancel.cancel(self.queue, slot.index, schedule)
    end
    return true
end

function AQD_Panel:onMouseUp(x, y)
    return true
end

local panel = nil

local function onCreatePlayer(playerNum, player)
    if playerNum ~= 0 then
        return
    end
    if panel then
        panel:removeFromUIManager()
    end
    panel = AQD_Panel:new(playerNum)
    panel:initialise()
    panel:addToUIManager()
end

Events.OnCreatePlayer.Add(onCreatePlayer)
