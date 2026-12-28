-- Run on a Studio playtest's client. These menus run offscreen with no real battle requests.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.Client
local Story = require(client.Story.StoryMenu)
local Rush = require(client.BossRush.RushDecision)
local Raid = require(client.Raids.RaidsMenu)
local World = require(client.WorldBoss.WorldBossMenu)
local Config = require(game.ReplicatedStorage.Features.Gear.GearConfig)
local layer = Instance.new("Frame")
layer.Size = UDim2.fromOffset(693, 390)
layer.Position = UDim2.fromScale(4, 4)
layer.Parent = player.PlayerGui.BattleOverlay.Backdrop.Canvas

-- AUTO behind an open menu (owner, 2026-12-28): the results stay off the screen while it goes on, and the one it
-- stopped at shows once the menu is closed.
local function behindMenus(menu, win, lost, view, fights)
	local shade = menu.result.shade
	Story.setData(menu, view)
	local before = #fights
	Story.showResult(menu, win, true)
	Story.autoContinue(menu, "Repeat", 0.3)
	assert(Story.resultHeld(menu) and not shade.Visible, "a held result is on the screen")
	Story.releaseResult(menu)
	assert(not shade.Visible, "a held result shows while AUTO goes on")
	task.wait(0.6)
	assert(#fights == before + 1 and fights[#fights] == win.key, "AUTO stopped behind the menu")
	assert(not Story.resultOpen(menu) and not Story.resultHeld(menu), "the result stayed after AUTO went on")
	Story.showResult(menu, lost, true)
	Story.autoContinue(menu, "Repeat", 0.06)
	task.wait(0.3)
	assert(Story.resultHeld(menu) and not shade.Visible, "a loss popped over the menu")
	Story.releaseResult(menu)
	assert(shade.Visible and not Story.resultHeld(menu), "the loss didn't show once the menu closed")
	Story.showResult(menu, win)
	assert(shade.Visible, "a result without a menu open isn't on the screen")
	Story.hideResult(menu)

	local covered, left = true, 0
	local own = Instance.new("Frame")
	own.Size = UDim2.fromScale(1, 1)
	own.Parent = layer
	local raid = Raid.create(own, {
		covered = function()
			return covered
		end,
		focus = function() end,
		leave = function()
			left += 1
		end,
	})
	local modal = own:FindFirstChild("Raids")
	local function result(won)
		return {
			boss = "RaidMadRobot",
			won = won,
			difficulty = "Normal",
			bossLeft = if won then nil else 19,
			gems = 34,
			scroll = "small",
			scrolls = 3,
			ore = 2,
			tokens = 1,
			doomTokens = 0,
			soldGems = 0,
			autoSold = false,
			seconds = 60,
			falls = 1,
			raidsWon = 1,
			opened = {},
		}
	end
	raid.event("AutoRaid", true)
	raid.event("RaidResult", result(true))
	raid.event("RaidAgain", 3)
	raid.close()
	raid.release()
	assert(raid.waits() and not modal.Visible and left == 0, "AUTO RAID's result popped over the menu, or it left")
	raid.loaded(true)
	assert(not raid.waits() and not modal.Visible, "the result stayed after the next raid started")
	raid.event("RaidResult", result(true))
	raid.event("RaidAgain", 3)
	raid.event("AutoRaidStopped", "YOUR GEAR BAG IS FULL")
	assert(raid.waits() and not modal.Visible, "a stopped AUTO RAID popped over the menu")
	raid.release()
	local said = modal:FindFirstChild("Notice", true)
	assert(modal.Visible and said and said.Text == "YOUR GEAR BAG IS FULL", "why AUTO RAID stopped isn't said")
	raid.loaded(false)
	-- Its own pages count as a menu: the next raid starts behind them, and they stay open.
	raid.open()
	raid.event("RaidResult", result(true))
	raid.event("RaidAgain", 3)
	raid.loaded(true)
	assert(modal.Visible, "the raids' own page closed as the next raid started")
	raid.close()
	covered = false
	raid.event("RaidResult", result(true))
	assert(modal.Visible and not raid.waits(), "a result without a menu open isn't on the screen")
	raid.loaded(true)
	raid.event("AutoRaid", false)
	covered = true
	raid.event("RaidResult", result(false))
	assert(modal.Visible and not raid.waits(), "without AUTO RAID a result waits")
	raid.loaded(true)

	local asked, watched = {}, nil
	local world = World.create(own, {
		watch = function(on)
			watched = on
		end,
		fight = function(window)
			table.insert(asked, window)
		end,
		back = function() end,
		leave = function() end,
	})
	local shown = own:FindFirstChild("WorldBoss") or own:FindFirstChild("WorldBossMenu")
	local fought = { window = 7, boss = "Galaxus", damage = 5000, total = 5000, ending = "Time" }
	local function state(fell)
		return {
			window = 7,
			boss = "Galaxus",
			hp = 1e9,
			damage = 5000,
			open = true,
			fell = fell,
			now = 100,
			endsAt = 9000,
			you = { damage = 5000 },
			top = {},
		}
	end
	world.setAuto(true)
	world.result(fought, true)
	world.state(state(false))
	world.close()
	world.release()
	assert(world.waits() and not shown.Visible and watched == true, "World Boss's result popped over the menu")
	task.wait(2.6)
	assert(#asked == 1 and asked[1] == 7, "AUTO FIGHT stopped behind the menu")
	world.loaded()
	assert(not world.waits() and not shown.Visible and watched == false, "his result stayed after the next fight")
	world.result(fought, true)
	world.state(state(true))
	task.wait(0.5)
	assert(world.waits() and not shown.Visible and not world.autoOn(), "AUTO FIGHT goes on after he fell")
	world.release()
	assert(shown.Visible, "his last result didn't show once the menu closed")
	world.close()
	own:Destroy()
end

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
	behindMenus(menu, win, lost, view, fights)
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
	return "Story timers, results behind menus, Rush expiration and compact raid tips passed"
end
local ok, message = pcall(run)
layer:Destroy()
assert(ok, message)
return message
