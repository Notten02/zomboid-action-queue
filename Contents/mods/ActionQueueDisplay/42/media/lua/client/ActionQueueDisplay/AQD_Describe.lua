-- Turns a queued timed action into what the panel shows: an icon texture and a readable name.
-- Reads only fields the vanilla actions set themselves (Type, item, jobType, craftRecipe, recipe, recipeItem), so any
-- action, including ones from other mods, gets at least a generic icon and a name derived from its class name.

local Describe = {}

-- Action type (the name the class passes to derive, read from action.Type) -> { translation key, text used when the
-- key is missing }.
Describe.VERBS = {
    ISEatFoodAction = { "ContextMenu_Eat", "Eat" },
    ISDrinkFromBottle = { "ContextMenu_Drink", "Drink" },
    ISDrinkFluidAction = { "ContextMenu_Drink", "Drink" },
    ISReadABook = { "ContextMenu_Read", "Read" },
    ISWearClothing = { "ContextMenu_Wear", "Wear" },
    ISUnequipAction = { "ContextMenu_Unequip", "Unequip" },
    ISDismantleAction = { "ContextMenu_Dismantle", "Dismantle" },
    ISDropWorldItemAction = { "ContextMenu_Drop", "Drop" },
    ISApplyBandage = { "ContextMenu_Bandage", "Bandage" },
    ISWashYourself = { "ContextMenu_Wash", "Wash" },
    ISTakePillAction = { nil, "Take" },
    ISWalkToTimedAction = { "ContextMenu_Walk_to", "Walk to" },
    ISWalkToTimedActionF = { "ContextMenu_Walk_to", "Walk to" },
}

-- Action type -> vanilla UI texture, for actions without an item or recipe icon.
Describe.TYPE_ICONS = {
    ISWalkToTimedAction = "media/ui/emotes/autowalk_on.png",
    ISWalkToTimedActionF = "media/ui/emotes/autowalk_on.png",
    ISDismantleAction = "media/ui/Furniture_Disassemble.png",
    ISDestroyStuffAction = "media/ui/Furniture_Disassemble.png",
    ISBuildAction = "media/ui/Build_Tool.png",
    ISSitOnGround = "media/ui/emotes/sit_on.png",
    ISRestAction = "media/ui/emotes/sit_on.png",
}

Describe.DEFAULT_ICON = "media/ui/emotes/gears.png"

local function try(fn)
    local ok, value = pcall(fn)
    if ok then
        return value
    end
    return nil
end

local function nonEmpty(value)
    if type(value) == "string" and value ~= "" then
        return value
    end
    return nil
end

-- The InventoryItem behind a field: the item itself, or the item an IsoWorldInventoryObject holds. Many actions keep
-- doors, windows or other world objects in `item`; those are not items and give nil.
function Describe.inventoryItem(value)
    if value == nil then
        return nil
    end
    if instanceof(value, "InventoryItem") then
        return value
    end
    if instanceof(value, "IsoWorldInventoryObject") then
        return try(function() return value:getItem() end)
    end
    return nil
end

-- "ISCleanBandage" -> "Clean Bandage", "ISWalkToTimedAction" -> "Walk To".
function Describe.humanize(typeName)
    local s = tostring(typeName or "")
    s = (s:gsub("^IS", ""))
    s = (s:gsub("TimedAction$", ""))
    s = (s:gsub("Action$", ""))
    s = (s:gsub("(%l)(%u)", "%1 %2"))
    if s == "" then
        return "?"
    end
    return s
end

local function verb(typeName)
    local entry = Describe.VERBS[typeName]
    if not entry then
        return nil
    end
    ---@diagnostic disable-next-line: missing-parameter
    local text = entry[1] and getTextOrNull(entry[1])
    return nonEmpty(text) or entry[2]
end

local function itemName(action)
    local item = Describe.inventoryItem(action.item)
    return item and nonEmpty(try(function() return item:getDisplayName() end))
end

function Describe.label(action)
    if type(action) ~= "table" then
        return "?"
    end
    local text = nonEmpty(action.jobType)
    if text then
        return text
    end
    if action.craftRecipe then
        text = nonEmpty(try(function() return action.craftRecipe:getTranslationName() end))
        if text then
            return text
        end
    end
    if action.recipe then
        text = nonEmpty(try(function() return action.recipe:getName() end))
        if text then
            return text
        end
    end
    local name = itemName(action)
    local base = verb(action.Type) or Describe.humanize(action.Type)
    if name then
        return base .. ": " .. name
    end
    return base
end

local function itemTexture(value)
    local item = Describe.inventoryItem(value)
    return item and try(function() return item:getTex() end)
end

local function findTexture(action)
    local tex = itemTexture(action.item)
    if tex then
        return tex
    end
    tex = itemTexture(action.recipeItem)
    if tex then
        return tex
    end
    if action.craftRecipe then
        tex = try(function() return action.craftRecipe:getIconTexture() end)
        if tex then
            return tex
        end
    end
    local path = Describe.TYPE_ICONS[action.Type]
    tex = path and getTexture(path)
    if tex then
        return tex
    end
    return getTexture(Describe.DEFAULT_ICON)
end

-- The icon is looked up once per action and kept on the action table; the label is not cached because some actions
-- (inventory transfers) only set their jobType when they start.
function Describe.texture(action)
    if type(action) ~= "table" then
        return nil
    end
    if action._aqdTexture == nil then
        action._aqdTexture = findTexture(action) or false
    end
    return action._aqdTexture or nil
end

return Describe
