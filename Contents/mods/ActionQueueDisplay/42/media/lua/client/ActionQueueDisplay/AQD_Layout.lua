-- Where each icon goes in the panel. Pure: no game calls, so the specs can check it.
--
-- The running action gets a large slot with a progress bar under it; the queued ones follow to the right as smaller
-- slots, bottom-aligned with it. Past MAX_QUEUED the rest collapse into one "+N" slot.

local Layout = {}

Layout.PAD = 4
Layout.GAP = 4
Layout.CURRENT = 48
Layout.QUEUED = 32
Layout.BAR_GAP = 2
Layout.BAR_HEIGHT = 4
Layout.MAX_QUEUED = 8

-- count: number of actions in the queue. Returns nil when there is nothing to show, otherwise
-- { width, height, bar = {x, y, w, h}, slots = { {index, x, y, w, h} or {more = n, x, y, w, h}, ... } }.
function Layout.compute(count)
    if count < 1 then
        return nil
    end
    local pad, gap = Layout.PAD, Layout.GAP
    local big, small = Layout.CURRENT, Layout.QUEUED
    local slots = { { index = 1, x = pad, y = pad, w = big, h = big } }
    local x = pad + big + gap
    local smallY = pad + big - small
    local queued = count - 1
    local shown = math.min(queued, Layout.MAX_QUEUED)
    for i = 1, shown do
        slots[#slots + 1] = { index = i + 1, x = x, y = smallY, w = small, h = small }
        x = x + small + gap
    end
    if queued > shown then
        slots[#slots + 1] = { more = queued - shown, x = x, y = smallY, w = small, h = small }
        x = x + small + gap
    end
    local barY = pad + big + Layout.BAR_GAP
    return {
        width = x - gap + pad,
        height = barY + Layout.BAR_HEIGHT + pad,
        bar = { x = pad, y = barY, w = big, h = Layout.BAR_HEIGHT },
        slots = slots,
    }
end

-- The slot under panel-relative point (x, y), or nil.
function Layout.hit(layout, x, y)
    if not layout or not x or not y then
        return nil
    end
    for _, slot in ipairs(layout.slots) do
        if x >= slot.x and x < slot.x + slot.w and y >= slot.y and y < slot.y + slot.h then
            return slot
        end
    end
    return nil
end

return Layout
