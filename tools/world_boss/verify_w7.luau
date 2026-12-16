-- Run on the Studio playtest client. Uses an isolated UI layer, synthetic snapshots and no remotes.
local player = game.Players.LocalPlayer
local client = player.PlayerScripts.Client
local Menu = require(client.WorldBoss.WorldBossMenu)
local Loot = require(client.WorldBoss.LootReveal)
local Rules = require(game.ReplicatedStorage.Features.WorldBoss.WorldBossRules)
local root = Instance.new("Frame")
root.Name = "W7Test"
root.Position = UDim2.fromScale(4, 4)
root.Size = UDim2.fromScale(1, 1)
root.Parent = player.PlayerGui.BattleOverlay.Backdrop.Canvas
local function run()
	local watches = 0
	local left = false
	local menu = Menu.create(root, {
		watch = function(on)
			watches += if on then 1 else -1
		end,
		fight = function()
			error("unexpected start")
		end,
		leave = function()
			left = true
		end,
		back = function() end,
	})
	local content = root.WorldBoss.Stage.Holder.Panel.Rim.Body.Content
	local lobby = content.Lobby
	local ranks = lobby.Standings.Leaderboard.Ranks
	local window = Rules.windowOf(os.time())
	local s = {
		window = window,
		boss = Rules.bossOf(window).id,
		now = Rules.windowStart(window) + 10,
		endsAt = Rules.windowEnd(window),
		open = true,
		fell = false,
		hp = 25e9,
		damage = 100e6,
		top = {},
		you = { rank = 3, damage = 5e6 },
	}
	for i = 1, 50 do
		table.insert(s.top, { name = "Test" .. i, userId = i, damage = 15e6 / i })
	end
	menu.open()
	menu.state(s)
	task.wait(0.3)
	assert(#ranks:GetChildren() == 50 and ranks.Row3.Player.Text == "Test3", "top 50")
	assert(math.abs(ranks.AbsoluteCanvasSize.Y / ranks.AbsoluteWindowSize.Y - 12.5) < 0.1, "four rows per viewport")
	ranks.CanvasPosition = Vector2.new(0, 100)
	menu.state(s)
	assert(ranks.CanvasPosition.Y > 0, "scroll reset during refresh")
	assert(lobby.Arena.Bags.Text:find("8  ") and lobby.Arena.Fight.Interactable, "rank bonus or start")
	s.open = false
	menu.state(s)
	assert(lobby.Arena.Bags.Text:find("8  ") and not lobby.Arena.Fight.Interactable, "full bags when closed")
	s.fell = true
	s.damage = s.hp
	menu.state(s)
	assert(lobby.Arena.SharedHP.Health.Size.X.Scale == 0, "depleted bar")
	menu.close()
	assert(watches == 0, "lobby watch")
	menu.result({ window = window, boss = s.boss, ending = "Time", damage = 500, total = 5e6 })
	menu.state(s)
	local summary = content.Summary
	assert(
		not summary.Again.Visible and not summary.AutoFight.Visible and summary.ThisFight.Value.Text == "500",
		"closed result"
	)
	assert(summary.Total.Value.Text == "5,000,000" and summary.Progress.Text == "FINAL RANKS PENDING", "await payment")
	menu.paid({ window = window - 1, damage = 20, rank = 1, bags = 42 })
	assert(not summary.ViewBags.Visible, "wrong window")
	menu.paid({ window = window, damage = 5e6, rank = 4, bags = 4, fell = true })
	assert(
		summary.ViewBags.Visible and summary.Bags.Value.Text == "4" and summary.Rank.Value.Text == "#4",
		"paid result"
	)
	menu.close()
	assert(left and watches == 0, "leave and unwatch")
	local loot = Loot.create(root)
	for _, n in { 1, 5, 100 } do
		loot.opened({
			opened = n,
			bag = "CosmicLootBag",
			gems = 5000 * n,
			ore = 500 * n,
			emblemTokens = 20 * n,
			left = 1,
			stopped = "",
			pieces = table.create(n, { gearId = "PlanetbreakerGauntlet", quality = 0, soldGems = 10 }),
		})
		local list = root.LootReveal.Stage.Holder.Panel.Rim.Body.Content:WaitForChild("Pieces", 4)
		task.wait(0.4)
		assert(list and #list:GetChildren() == n and list.Drop1.Kept.Text:find("AUTO SOLD"), "sale receipt")
		assert(list.Drop1.AbsoluteSize.Y <= list.AbsoluteWindowSize.Y, "clipped reveal")
		assert(
			math.abs(list.AbsoluteCanvasSize.Y / list.AbsoluteWindowSize.Y - math.max(1, n / 3)) < 0.1,
			"list height"
		)
		root.LootReveal:Destroy()
	end
	return "W7 standings, rewards, results, close, and 1/5/100-piece receipts passed"
end
local ok, message = pcall(run)
root:Destroy()
assert(ok, message)
return message
