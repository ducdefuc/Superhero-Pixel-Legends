-- Studio playtest client. These menus run offscreen with no real battle requests.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.Client
local Story = require(client.Story.StoryMenu)
local Rush = require(client.BossRush.RushDecision)
local Raid = require(client.Raids.RaidsMenu)
local Config = require(game.ReplicatedStorage.Features.Gear.GearConfig)
local layer = Instance.new("Frame")
layer.Size = UDim2.fromOffset(693, 390)
layer.Position = UDim2.fromScale(4, 4)
layer.Parent = player.PlayerGui.BattleOverlay.Backdrop.Canvas

local function run()
	local fights = {}
	local exits = 0
	local menu = Story.create(layer, {
		onFight = function(key)
			table.insert(fights, key)
		end,
		onInfinite = function()
			exits += 1
		end,
		onClose = function() end,
		onBack = function() end,
	})
	local win = {
		won = true,
		seconds = 36,
		falls = 0,
		gems = 65,
		ore = 6,
		firstClearGems = 50,
		gearSold = 0,
		gearSoldGems = 0,
		gearAutoSold = 0,
		gearAutoSoldGems = 0,
		difficulty = "Normal",
		improved = true,
		key = "1-1-1",
		stars = 3,
		best = 3,
		firstClear = true,
		xp = 30,
		smallScrolls = 1,
		mediumScrolls = 0,
		eggs = 1,
		emblemTokens = 1,
		material = "",
		materials = 0,
		gear = {},
		levelsGained = 0,
		heroXp = 15,
		heroLevels = {},
	}
	local view = { gear = {}, story = { Normal = { ["1-1-1"] = 3 } } }
	Story.setData(menu, { gear = {}, story = { Normal = {} } })
	Story.showResult(menu, win)
	assert(not menu.result.nextKey, "auto started before unlock")
	Story.autoContinue(menu, "Next", 0.3)
	Story.setData(menu, view)
	task.wait(0.65)
	assert(#fights == 1 and fights[1] == "1-1-2", "delayed unlock did not start next")
	Story.showResult(menu, win)
	Story.autoContinue(menu, "Repeat", 0.06)
	task.wait(0.2)
	assert(#fights == 2 and fights[2] == win.key, "repeat changed stage")
	local last = table.clone(win)
	last.key = "1-10-6"
	Story.showResult(menu, last)
	Story.autoContinue(menu, "Next", 0.06)
	task.wait(0.2)
	assert(#fights == 2 and menu.result.autoMode == "Off" and Story.resultOpen(menu), "loop at end of route")
	local lost = table.clone(win)
	lost.won = false
	lost.stars = 0
	lost.firstClear = false
	Story.showResult(menu, lost)
	Story.autoContinue(menu, "Repeat", 0.06)
	task.wait(0.2)
	assert(exits == 0 and Story.resultOpen(menu) and menu.result.edit.root.Visible, "loss dismissed")
	Story.showResult(menu, win)
	Story.autoContinue(menu, "Repeat", 0.06)
	Story.setData(menu, { story = view.story, gear = table.create(Config.BAG, {}) })
	task.wait(0.2)
	assert(#fights == 2 and menu.result.bagFull and menu.result.autoMode == "Off", "late full bag did not stop timer")
	Story.hideResult(menu)
	local requests = 0
	local decision = Rush.create(layer, {
		FireServer = function()
			requests += 1
		end,
	}, function()
		return false
	end)
	local items =
		{ { gearId = "MeridianRiftLance", quality = 0.9 }, { gearId = "AbsoluteCosmosAstrolabe", quality = 0.75 } }
	decision.show({ id = 16, wave = 3, items = {}, seconds = 1 })
	task.wait(0.22)
	local panel = layer:FindFirstChild("Decision")
	local banner = panel:FindFirstChild("NextBoss", true)
	assert(banner.Portrait.Image ~= "" and banner:FindFirstChild("Name").Text == "EZZON", "missing next boss")
	for name, amount in { Gems = "470", Ore = "11", Tokens = "3" } do
		local tile = panel:FindFirstChild(name, true)
		assert(tile.Icon.Image ~= "" and tile.Value.Text == amount and tile.Value.TextFits, "bad Rush tile " .. name)
	end
	assert(not panel:FindFirstChild("GearDetails", true), "empty pile showed gear rows")
	decision.show({ id = 17, wave = 3, items = items, seconds = 0.6 })
	decision.expired(16)
	task.wait(0.25)
	local list = layer:FindFirstChild("GearDetails", true)
	assert(list and math.abs(list.AbsoluteCanvasSize.Y / list.AbsoluteWindowSize.Y - 1) < 0.1, "two gear rows must fit")
	task.wait(0.55)
	assert(not layer:FindFirstChild("Decision") and requests == 0, "expired break took action")
	decision.reset()
	local raid = Raid.create(layer, {})
	for _, id in { "RaidDeceptiveGod", "RaidMadRobot", "RaidGauntletTitan", "RaidDrDemise" } do
		raid.event("RaidResult", {
			boss = id,
			won = false,
			difficulty = "Normal",
			bossLeft = 19,
			seconds = 60,
			falls = 4,
			raidsWon = 1,
			opened = {},
		})
		task.wait(0.2)
		local box = layer:FindFirstChild("TipBox", true)
		local tip = box and box:FindFirstChild("Tip", true)
		assert(tip and tip.TextFits, "clipped raid tip " .. id)
	end
	return "Story timers, Rush expiration and compact raid tips passed"
end
local ok, message = pcall(run)
layer:Destroy()
assert(ok, message)
return message
