-- The PLAY menu without a card for the Emperor God event (owner, 2026-12-25: the battle screen's LIMITED EVENT
-- button opens it instead; docs/EMPEROR_GOD.md). Run on a Studio playtest's Client. Mounts the real menu off the
-- screen and checks that the event's dates change nothing in it, that its six modes are there, and that an
-- event fight is still named in the active strip.
local replicated = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local PlayMenu = require(player.PlayerScripts.Client.Play.PlayMenu)
local window = require(replicated.Features.Events.LimitedEvents).EmperorGod

local MODES = { "InfiniteCard", "WorldBossCard", "RaidsCard", "OriginBossCard", "BossRushCard", "ArenaCard" }
local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end

local layer = Instance.new("Frame")
layer.Position = UDim2.fromScale(4, 4)
layer.Parent = player.PlayerGui.BattleOverlay.Backdrop.Canvas
local callbacks = setmetatable({}, {
	__index = function()
		return function() end
	end,
})
local startsAt, endsAt = window.startsAt, window.endsAt
local function setEvent(on)
	local now = workspace:GetServerTimeNow()
	window.startsAt, window.endsAt = now - 7200, if on then now + 7200 else now - 3600
end

local ran, failure = pcall(function()
	for _, size in { Vector2.new(1226, 765), Vector2.new(844, 390), Vector2.new(667, 375) } do
		layer.Size = UDim2.fromOffset(size.X, size.Y)
		setEvent(false)
		local menu = PlayMenu.create(layer, callbacks)
		PlayMenu.open(menu)
		task.wait(0.6)
		local shade = menu.modal.shade
		local grid = shade:FindFirstChild("ModesGrid", true)
		local function look()
			local seen = {}
			for _, name in MODES do
				local card = grid:FindFirstChild(name)
				check(card ~= nil and card.Visible, `{size}: no {name}`)
				table.insert(seen, if card then `{card.Position} {card.Size}` else "nothing")
			end
			local cards = 0
			for _, child in grid:GetChildren() do
				cards += if child:IsA("Frame") then 1 else 0
			end
			check(cards == #MODES, `{size}: {cards} cards`)
			return table.concat(seen, " / ")
		end
		local without = look()
		check(grid:FindFirstChild("EventCard") == nil, `{size}: the event has a card`)
		setEvent(true)
		task.wait(1.5)
		check(look() == without, `{size}: the event moves the cards`)
		PlayMenu.setStage(menu, "EMPEROR GOD")
		check(
			menu.activeWaveLabel.Text == "EMPEROR GOD — ACTIVE NOW",
			`{size}: the strip says {menu.activeWaveLabel.Text}`
		)
		PlayMenu.close(menu)
		shade:Destroy()
	end
end)
window.startsAt, window.endsAt = startsAt, endsAt
layer:Destroy()
if not ran then
	return `FAILED: {failure}`
end
if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks`
