--!strict
-- The guilds' loot bag (docs/GUILDS.md, "The bag"): what's in it and how often, before anything is opened or bought, and
-- OPEN. A tap on a hero or a piece shows what it does. What came out is BagScene's.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local BagScene = require(script.Parent.BagScene)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT, RIGHT = GuildKit.LEFT, GuildKit.RIGHT
local COLUMNS = 2
-- A row's height and the air under it, in shares of the list's height; the first drop's row is taller.
local FIRST, ROW, AIR = 0.215, 0.143, 0.014

export type BagWindow = {
	window: GuildKit.Window,
	show: (bagId: string) -> (),
	opened: (opened: BagScene.Opened) -> (),
	refused: (reason: string) -> (),
}

local BagWindow = {}

function BagWindow.create(layer: Frame, context: GuildKit.Context): BagWindow
	local window = GuildKit.window(layer, "GuildBag", "", at(0.84, 0.86), 49)
	local content = window.content
	local shown = GuildConfig.BAGS[1]
	-- Until the server answers.
	local waiting = false

	-- The bag, on the left.
	local side = GuildTheme.card("Side", at(0.01, 0.035), at(0.37, 0.935), content, 6)
	GuildTheme.trim(side, true)
	local bagView = MoreKit.frame("Bag", at(0, 0), at(1, 1), side, 7)
	local glow = GuildTheme.picture("Glow", UiIcons.Guild.Spot, at(0.5, 0.36), at(1, 0.7), bagView, 7)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.ImageColor3, glow.ImageTransparency = C.CyanLight, 0.62
	local picture = GuildTheme.picture("Picture", "", at(0.5, 0.37), at(0.8, 0.6), bagView, 8)
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	local held = text(bagView, "Held", "", LOOK.Gold, 0.06, 0.685, 0.88, 0.07)
	local one = MoreKit.button("Open", "OPEN", at(0.07, 0.8), at(0.86, 0.14), bagView, "Green", 10)
	local many = MoreKit.button("OpenMany", "", at(0.51, 0.8), at(0.43, 0.14), bagView, "Gold", 10)

	-- What a tapped drop does, over it.
	local drop = MoreKit.frame("Drop", at(0, 0), at(1, 1), side, 7)
	drop.Visible = false
	local dropPicture = GuildTheme.picture("Picture", "", at(0.5, 0.17), at(0.5, 0.29), drop, 8)
	dropPicture.AnchorPoint = Vector2.new(0.5, 0.5)
	local dropName = text(drop, "Name", "", C.White, 0.05, 0.33, 0.9, 0.062)
	local dropKind = text(drop, "Kind", "", LOOK.Soft, 0.05, 0.397, 0.9, 0.042)
	local function part(y: number, height: number): (TextLabel, TextLabel)
		local title = text(drop, "Title", "", LOOK.Gold, 0.07, y, 0.86, 0.045, LEFT)
		local body = text(drop, "Body", "", LOOK.Words, 0.07, y + 0.05, 0.86, height, LEFT)
		body.TextWrapped = true
		body.TextYAlignment = Enum.TextYAlignment.Top
		return title, body
	end
	local passiveName, passiveText = part(0.457, 0.14)
	local abilityName, abilityText = part(0.655, 0.14)
	local back = MoreKit.button("Back", "BACK", at(0.2, 0.865), at(0.6, 0.105), drop, "Blue", 10)
	back.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		drop.Visible, bagView.Visible = false, true
	end)

	local function explain(entry: GuildConfig.Drop)
		local heroId, gearId = entry.hero, entry.gear
		BagScene.picture(dropPicture, entry)
		dropName.Text = BagScene.nameOf(entry)
		dropName.TextColor3 = C.Rarity[GuildBag.rarity(entry)]
		if heroId then
			local hero = HeroDefinitions[heroId]
			dropKind.Text = `{string.upper(hero.rarity)} HERO`
			passiveName.Text, passiveText.Text = "ONLY FROM GUILDS", hero.elsewhere or ""
			abilityName.Text, abilityText.Text = "", ""
		elseif gearId then
			local gear = GearDefinitions[gearId]
			dropKind.Text = `{string.upper(gear.rarity)} {string.upper(gear.slot)}`
			-- As it is at the best roll, like the menus' other pieces nobody owns yet.
			local name, about = GearStats.describePassive(gearId, 1)
			passiveName.Text, passiveText.Text = string.upper(name or ""), about or ""
			local power, does = GearStats.describeAbility(gearId, 1)
			abilityName.Text, abilityText.Text = string.upper(power or ""), does or ""
		end
		bagView.Visible, drop.Visible = false, true
	end

	-- What's in it, on the right: the best first, over the whole width.
	text(content, "Title", "ONE OF THESE IN EVERY BAG", LOOK.Words, 0.4, 0.035, 0.59, 0.055)
	local list = MoreKit.frame("List", at(0.4, 0.105), at(0.59, 0.865), content, 6)
	local function fill()
		list:ClearAllChildren()
		for index, entry in shown.drops do
			local first = index == 1
			local column, row = (index - 2) % COLUMNS, (index - 2) // COLUMNS
			local color = C.Rarity[GuildBag.rarity(entry)]
			local card = GuildTheme.plate(
				`Drop{index}`,
				if first then at(0, 0) else at(column * 0.506, FIRST + AIR + row * (ROW + AIR)),
				if first then at(1, FIRST) else at(0.494, ROW),
				list,
				7
			)
			SuperheroTheme.rarityStroke(SuperheroTheme.stroke(card, color, 2), GuildBag.rarity(entry))
			local icon = GuildTheme.picture(
				"Picture",
				"",
				at(if first then 0.09 else 0.13, 0.5),
				at(if first then 0.16 else 0.22, 0.9),
				card,
				8
			)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			BagScene.picture(icon, entry)
			local name = BagScene.nameOf(entry)
			-- (A piece's slot is on its picture: on a phone both words together are too small to read.)
			local gearId = entry.gear
			local kind = if gearId then string.upper(GearDefinitions[gearId].rarity) else BagScene.kindOf(entry)
			if first then
				text(card, "Name", name, color, 0.19, 0.16, 0.5, 0.4, LEFT)
				text(card, "Kind", kind, LOOK.Soft, 0.19, 0.6, 0.5, 0.23, LEFT)
				text(card, "Odds", GuildBag.percent(entry), LOOK.Gold, 0.7, 0.25, 0.27, 0.5, RIGHT)
			else
				text(card, "Name", name, C.White, 0.26, 0.14, 0.71, 0.33, LEFT)
				text(card, "Kind", kind, color, 0.26, 0.55, 0.42, 0.27, LEFT)
				text(card, "Odds", GuildBag.percent(entry), LOOK.Gold, 0.69, 0.51, 0.28, 0.35, RIGHT)
			end
			if entry.hero or entry.gear then
				GuildKit.veil(card, 12, function()
					SoundPlayer.play("ui_click")
					explain(entry)
				end)
			end
		end
	end

	local function count(): number
		local view = context.view
		return if view then view.guild.bags[shown.id] or 0 else 0
	end
	window.update = function()
		local have = count()
		local most = math.min(have, GuildConfig.BAG_OPEN_MOST)
		held.Text = if have > 0 then `YOU HAVE {SuperheroTheme.withCommas(have)}` else "YOU HAVE NONE"
		one.setPalette(MoreKit.PALETTES[if have > 0 and not waiting then "Green" else "Slate"])
		many.setPalette(MoreKit.PALETTES[if waiting then "Slate" else "Gold"])
		many.root.Visible = most > 1
		many.setText(`OPEN {most}`)
		one.setText(if most > 1 then "OPEN 1" else "OPEN")
		one.root.Position = at(if most > 1 then 0.06 else 0.12, 0.8)
		one.root.Size = at(if most > 1 then 0.43 else 0.76, 0.14)
	end
	local function open(amount: number)
		if waiting then
			return
		elseif count() <= 0 then
			SoundPlayer.play("ui_error")
			context.toast("THE GUILD PASS, SHOP, BOSS AND RACE GIVE BAGS", false)
			return
		end
		waiting = true
		SoundPlayer.play("ui_click")
		context.send("OpenBag", shown.id, amount)
	end
	one.root.Activated:Connect(function()
		open(1)
	end)
	many.root.Activated:Connect(function()
		open(GuildConfig.BAG_OPEN_MOST)
	end)
	local scene = BagScene.create(layer, open, count)

	return {
		window = window,
		show = function(bagId: string)
			local bag = GuildBag.byId[bagId]
			if bag == nil then
				return
			end
			shown, waiting = bag, false
			window.titleLabel.Text = string.upper(bag.name)
			picture.Image = UiIcons.Guild.Bags[bag.id] or ""
			drop.Visible, bagView.Visible = false, true
			fill()
			window.show()
		end,
		opened = function(opened: BagScene.Opened)
			waiting = false
			if window.isOpen() and window.update then
				window.update()
			end
			scene.play(opened)
		end,
		refused = function(reason: string)
			waiting = false
			if window.isOpen() and window.update then
				window.update()
			end
			scene.hide()
			SoundPlayer.play("ui_error")
			context.toast(reason, false)
		end,
	}
end

return BagWindow
