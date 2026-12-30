--!strict
-- How the fight with the secret boss ended ("SecretBossResult"): what he dropped and paid, or where Infinite goes back
-- to. Infinite goes on by itself when the button's clock runs out, or on a tap. With a menu open it waits; if Infinite
-- goes on before that menu closes, it still shows what he dropped, or why the run is at wave 1 again.
local Features = game:GetService("ReplicatedStorage").Features
local TweenService = game:GetService("TweenService")

local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearStats = require(Features.Gear.GearStats)
local SecretBoss = require(Features.SecretBoss.SecretBoss)
local StatusEffects = require(Features.Battle.StatusEffects)
local UiIcons = require(Features.UI.UiIcons)
local RaidChrome = require(script.Parent.Parent.Raids.RaidChrome)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local ResultKit = require(script.Parent.Parent.UI.ResultKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local DuckStage = require(script.Parent.DuckStage)

local C, B, scale = Theme.COLORS, Theme.BUTTONS, UDim2.fromScale
local LEFT = Enum.TextXAlignment.Left

export type Results = {
	show: (result: SecretBoss.Result) -> (),
	-- Another battle is on the screen.
	loaded: () -> (),
}

local SecretBossResult = {}

local function gearCard(body: Frame, result: SecretBoss.Result)
	local plate =
		RaidChrome.plate(body, "Loot", 0.385, 0.5, 0.605, 0.29, 21, { sliceScale = 0.64, insetX = 9, insetY = 7 })
	local drop = result.drop
	local gear = if drop then GearDefinitions[drop.gearId] else nil
	if drop == nil or gear == nil then
		Theme.text("None", "NO GEAR THIS TIME", C.Muted, scale(0.08, 0.33), scale(0.84, 0.34), plate, {
			strokeThickness = 1.5,
			zIndex = 24,
		})
		return
	end
	local tint = C.Rarity[gear.rarity] or C.Gold
	local holder = MenuKit.frame("Card", C.Ink, scale(0.01, 0.03), scale(0.25, 0.94), plate)
	holder.BackgroundTransparency = 1
	holder.ZIndex = 23
	local tile = RaidChrome.rarityTile(holder, "Tile", 0, 0, 1, 1, 23, gear.rarity, false)
	local icon = Theme.icon("Gear", "", scale(0.06, 0.06), scale(0.88, 0.88), tile.plate, false)
	icon.ZIndex = 27
	MenuKit.showGear(icon, drop.gearId)
	local options = { align = LEFT, strokeThickness = 1.8, zIndex = 24 }
	Theme.text(
		"Name",
		string.upper(gear.name),
		tint:Lerp(C.White, 0.25),
		scale(0.29, 0.07),
		scale(0.69, 0.36),
		plate,
		options
	)
	Theme.text(
		"Rarity",
		`{string.upper(gear.rarity)}  •  GRADE {GearStats.grade(drop.quality)}`,
		C.OffWhite,
		scale(0.29, 0.46),
		scale(0.69, 0.2),
		plate,
		options
	)
	Theme.text(
		"Where",
		if result.soldGems > 0
			then `AUTO-SOLD FOR {result.soldGems} GEMS`
			elseif result.kept then "BAG FULL: IT COMES WHEN THERE'S ROOM"
			else "IT'S IN YOUR BAG",
		if result.kept then C.AmberLight else C.EmeraldLight,
		scale(0.29, 0.72),
		scale(0.69, 0.2),
		plate,
		options
	)
end

function SecretBossResult.create(
	layer: Frame,
	callbacks: {
		covered: () -> boolean,
		-- Back to Infinite.
		leave: () -> (),
	}
): Results
	-- Counts the results, so an old one's clock stops.
	local count = 0
	-- Whether the fight is still on the screen behind the result.
	local here = false
	local close: (() -> ())? = nil

	local function finish()
		count += 1
		local shut = close
		close = nil
		if shut then
			shut()
		end
	end

	local function open(result: SecretBoss.Result, left: () -> number)
		local won = result.won
		local m = Theme.modal({
			name = "SecretBossResult",
			parent = layer,
			title = if won then "VICTORY" else "DEFEAT",
			size = scale(0.72, 0.74),
		})
		m.shade.ZIndex = 80
		local body = m.content
		local mine = count
		close = function()
			m.shade:Destroy()
		end
		local stage, pose =
			DuckStage.create(body, scale(0.01, 0.025), scale(0.355, 0.765), { x = 0.5, y = 0.8, height = 0.52 }, 21)
		pose(if won then "death" else nil)
		local foot = MenuKit.frame("Foot", C.Ink, scale(0, 0.83), scale(1, 0.17), stage)
		foot.BackgroundTransparency = 0.25
		foot.ZIndex = 24
		Theme.text(
			"Name",
			string.upper(SecretBoss.BOSS.name),
			C.GoldLight,
			scale(0.04, 0.14),
			scale(0.92, 0.72),
			foot,
			{
				strokeThickness = 1.8,
				zIndex = 25,
			}
		)

		local banner = RaidChrome.alertPlate(
			body,
			"Ending",
			0.385,
			0.025,
			0.605,
			0.185,
			if won then UiIcons.Slices.Panels.Gold else UiIcons.Slices.Panels.Crimson,
			21
		)
		Theme.text(
			"Text",
			if won then "DUCK SEASON!" else "YOUR TEAM FELL",
			if won then C.GoldLight else C.White,
			scale(0.05, 0.1),
			scale(0.9, 0.8),
			banner,
			{ strokeThickness = 2.4, zIndex = 24 }
		)
		local tile = scale(0.296, 0.22)
		if won then
			local scrolls = `+{result.scrolls} {string.upper(result.scroll)}`
			ResultKit.tile(
				body,
				"Gems",
				scale(0.385, 0.25),
				tile,
				UiIcons.Gem,
				"GEMS",
				`+{Theme.withCommas(result.gems)}`,
				C.CyanLight
			)
			ResultKit.tile(
				body,
				"Scrolls",
				scale(0.694, 0.25),
				tile,
				UiIcons.Scrolls[result.scroll] or UiIcons.Scrolls.medium,
				"XP SCROLLS",
				scrolls,
				C.GoldLight
			)
			gearCard(body, result)
		else
			ResultKit.tile(
				body,
				"Left",
				scale(0.385, 0.25),
				tile,
				UiIcons.Hp,
				"HE HAD LEFT",
				`{result.bossLeft or 100}% HP`,
				C.AmberLight
			)
			ResultKit.tile(
				body,
				"Wave",
				scale(0.694, 0.25),
				tile,
				UiIcons.Boards.Wave,
				"INFINITE",
				`WAVE {result.wave}`,
				C.CrimsonLight
			)
			local plate = RaidChrome.plate(
				body,
				"Tip",
				0.385,
				0.5,
				0.605,
				0.29,
				21,
				{ sliceScale = 0.64, insetX = 10, insetY = 8 }
			)
			local tip = Theme.text(
				"Text",
				StatusEffects.richText(SecretBoss.BOSS.tip),
				C.OffWhite,
				scale(0.02, 0.06),
				scale(0.96, 0.88),
				plate,
				{ align = LEFT, strokeThickness = 1.3, zIndex = 24 }
			)
			tip.RichText = true
			tip.TextWrapped = true
		end

		local go = ResultKit.button(body, "Continue", "CONTINUE", 0.2, 0.82, 0.6, 0.165, B.Green)
		local function continue_()
			if mine ~= count then
				return
			end
			SoundPlayer.play("ui_click")
			local leave = here
			finish()
			if leave then
				callbacks.leave()
			end
		end
		go.root.Activated:Connect(continue_)
		m.closeButton.root.Activated:Connect(continue_)
		task.spawn(function()
			while mine == count do
				local seconds = math.ceil(left())
				go.setText(if here and seconds > 0 then `BACK TO WAVE {result.wave}  ({seconds})` else "CONTINUE")
				task.wait(0.2)
			end
		end)
		m.shade.Visible = true
		m.panelScale.Scale = 0.88
		TweenService:Create(m.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		SoundPlayer.play(
			if result.drop then "battle_drop_special" else "ui_modal_open",
			if result.drop then { force = true } else nil
		)
	end

	return {
		show = function(result: SecretBoss.Result)
			finish()
			here = true
			local mine, won = count, result.won
			local ends = os.clock() + result.next
			task.spawn(function()
				while mine == count and callbacks.covered() do
					task.wait(0.15)
				end
				if mine == count and (here or not won or result.drop) then
					open(result, function()
						return ends - os.clock()
					end)
				end
			end)
		end,
		loaded = function()
			here = false
			if close then
				finish()
			end
		end,
	}
end

return SecretBossResult
