-- Names and icons for queued actions.
local Fake = require("support/fake_actions")

insulate("Describe", function()
    Fake.installGlobals({ ContextMenu_Eat = "Eat", ContextMenu_Walk_to = "Walk to" })
    local Describe = require("ActionQueueDisplay/AQD_Describe")

    describe("label", function()
        it("uses the action's own jobType first", function()
            local a = Fake.action("ISInventoryTransferAction", { jobType = "Grabbing: Apple", item = Fake.item("Apple") })
            assert.are.equal("Grabbing: Apple", Describe.label(a))
        end)

        it("uses the craft recipe's translated name", function()
            local a = Fake.action("ISHandcraftAction", { craftRecipe = Fake.recipe("Dismantle Digital Watch") })
            assert.are.equal("Dismantle Digital Watch", Describe.label(a))
        end)

        it("combines a translated verb with the item name", function()
            local a = Fake.action("ISEatFoodAction", { item = Fake.item("Canned Beans") })
            assert.are.equal("Eat: Canned Beans", Describe.label(a))
        end)

        it("falls back to the built-in verb when the key is missing", function()
            local a = Fake.action("ISDrinkFromBottle", { item = Fake.item("Water Bottle") })
            assert.are.equal("Drink: Water Bottle", Describe.label(a))
        end)

        it("reads the item inside a world item", function()
            local a = Fake.action("ISEatFoodAction", { item = Fake.worldItem(Fake.item("Apple")) })
            assert.are.equal("Eat: Apple", Describe.label(a))
        end)

        it("ignores a non-item in the item field", function()
            local a = Fake.action("ISOpenCloseDoor", { item = { _class = "IsoDoor" } })
            assert.are.equal("Open Close Door", Describe.label(a))
        end)

        -- Vanilla's walk actions derive as "ISWalkToTimedAction" and "ISWalkToTimedActionF" (their Type), not by
        -- their file names.
        it("names both walk actions with vanilla's translated verb", function()
            assert.are.equal("Walk to", Describe.label(Fake.action("ISWalkToTimedAction")))
            assert.are.equal("Walk to", Describe.label(Fake.action("ISWalkToTimedActionF")))
        end)

        it("humanizes unknown class names", function()
            assert.are.equal("Clean Bandage", Describe.humanize("ISCleanBandage"))
            assert.are.equal("Walk To", Describe.humanize("ISWalkToTimedAction"))
            assert.are.equal("?", Describe.humanize(nil))
        end)

        it("survives an action whose methods throw", function()
            local broken = { getTranslationName = function() error("boom") end }
            local a = Fake.action("ISHandcraftAction", { craftRecipe = broken })
            assert.are.equal("Handcraft", Describe.label(a))
        end)
    end)

    describe("texture", function()
        it("prefers the item's icon", function()
            local a = Fake.action("ISEatFoodAction", { item = Fake.item("Apple") })
            assert.are.same(Fake.texture("item:Apple"), Describe.texture(a))
        end)

        it("uses the recipe item, then the recipe icon", function()
            local watch = Fake.action("ISHandcraftAction",
                { recipeItem = Fake.item("Watch"), craftRecipe = Fake.recipe("Dismantle", "scrap") })
            assert.are.same(Fake.texture("item:Watch"), Describe.texture(watch))
            local plain = Fake.action("ISHandcraftAction", { craftRecipe = Fake.recipe("Dismantle", "scrap") })
            assert.are.same(Fake.texture("recipe:scrap"), Describe.texture(plain))
        end)

        it("uses a UI icon per action type, then a generic one", function()
            local walk = Fake.action("ISWalkToTimedAction")
            assert.are.same(Fake.texture("media/ui/emotes/autowalk_on.png"), Describe.texture(walk))
            local walkF = Fake.action("ISWalkToTimedActionF")
            assert.are.same(Fake.texture("media/ui/emotes/autowalk_on.png"), Describe.texture(walkF))
            local other = Fake.action("ISSomethingNew")
            assert.are.same(Fake.texture(Describe.DEFAULT_ICON), Describe.texture(other))
        end)

        it("looks the icon up once per action", function()
            local calls = 0
            local item = Fake.item("Apple")
            item.getTex = function() calls = calls + 1; return Fake.texture("x") end
            local a = Fake.action("ISEatFoodAction", { item = item })
            Describe.texture(a)
            Describe.texture(a)
            assert.are.equal(1, calls)
        end)
    end)
end)
