--!strict
-- The LAB: the upgrades the leader and officers buy with the guild's points (one a level), two in each of three
-- branches, and the reactor's three boosts, which any member can pay for the whole guild with gems. One of them is picked, and the bar
-- below says what it does and has its one button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT = GuildKit.LEFT

local BRANCHES = { "GUILD", "GEAR", "BOSS" }
-- From one of a branch's two upgrades to the next: together they fill the card.
local STEP = 0.41
local PERK_ICONS: { [string]: string } = {
	Room = UiIcons.Heroes,
	Gems = UiIcons.Gem,
	Ore = UiIcons.Ore,
	Drops = UiIcons.Hammer,
	BossDamage = UiIcons.Atk,
	Fights = UiIcons.Boss,
}
-- A boost's picture and the reactor tube's light.
local BOOSTS: { [string]: { icon: string, light: Color3 } } = {
	HeroXp = { icon = UiIcons.Scrolls.large, light = C.EmeraldLight },
	Ore = { icon = UiIcons.Ore, light = C.CyanLight },
	Drops = { icon = UiIcons.Hammer, light = C.AmberLight },
}

type Picked = { kind: "Perk", perk: GuildConfig.Perk } | { kind: "Boost", boost: GuildConfig.Boost }

local LabRoom = {}

function LabRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Lab", "LAB", function()
		context.go("Headquarters")
	end)
	local picked: Picked = { kind = "Perk", perk = GuildConfig.PERKS[1] }
	local update: () -> ()

	-- The upgrades.
	local tree = GuildTheme.card("Upgrades", at(0.035, 0.155), at(0.6, 0.6), frame, 6)
	text(tree, "Title", "UPGRADES", LOOK.Gold, 0.03, 0.035, 0.4, 0.09, LEFT)
	local points = text(tree, "Points", "", LOOK.Words, 0.45, 0.045, 0.52, 0.07, GuildKit.RIGHT)
	local nodes = {}
	for column, branch in BRANCHES do
		local x = 0.025 + (column - 1) * 0.32
		text(tree, branch, branch, LOOK.Soft, x, 0.15, 0.31, 0.06)
		local spine = MoreKit.frame("Spine", at(x + 0.15, 0.26), at(0.01, 0), tree, 7)
		spine.BackgroundTransparency = 0
		spine.BackgroundColor3 = LOOK.Soft
		local row = 0
		for _, perk in GuildConfig.PERKS do
			if perk.branch ~= branch then
				continue
			end
			local y = 0.225 + row * STEP
			row += 1
			spine.Size = at(0.01, y - 0.2)
			local node = GuildTheme.card(perk.id, at(x, y), at(0.31, STEP - 0.08), tree, 8, 0.28)
			GuildKit.icon(node, "Icon", PERK_ICONS[perk.id], 0.17, 0.5, 0.46, 10)
			text(node, "Name", perk.name, C.White, 0.33, 0.21, 0.63, 0.23, LEFT, 10)
			-- A light for each rank.
			local pips: { Frame } = {}
			for rank = 1, perk.most do
				local pip = MoreKit.frame(`Pip{rank}`, at(0.33 + (rank - 1) * 0.122, 0.56), at(0.1, 0.2), node, 10)
				pip.BackgroundTransparency = 0
				SuperheroTheme.stroke(pip, C.Ink, 1.6)
				pips[rank] = pip
			end
			GuildKit.veil(node, 13, function()
				picked = { kind = "Perk", perk = perk }
				update()
			end)
			nodes[perk.id] = { card = node, pips = pips, perk = perk }
		end
	end

	-- The reactor.
	local reactor = GuildTheme.card("Reactor", at(0.65, 0.155), at(0.315, 0.6), frame, 6)
	text(reactor, "Title", "BOOSTS", LOOK.Gold, 0.05, 0.035, 0.9, 0.09)
	local tubes = {}
	for index, boost in GuildConfig.BOOSTS do
		local look = BOOSTS[boost.id]
		local tube = GuildTheme.card(boost.id, at(0.045 + (index - 1) * 0.31, 0.15), at(0.29, 0.815), reactor, 8, 0.28)
		local glass = GuildTheme.pit("Glass", at(0.16, 0.05), at(0.68, 0.64), tube, 9)
		glass.ClipsDescendants = true
		local fill = Instance.new("Frame")
		fill.Name = "Fill"
		fill.AnchorPoint = Vector2.new(0, 1)
		fill.Position = at(0, 1)
		fill.Size = at(1, 0)
		fill.BackgroundColor3 = look.light
		fill.BorderSizePixel = 0
		fill.ZIndex = 10
		fill.Parent = glass
		SuperheroTheme.gradient(fill, C.White, Color3.fromRGB(120, 120, 150), 90)
		local icon = SuperheroTheme.icon("Icon", look.icon, at(0.5, 0.5), at(0.8, 0.8), glass)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeXX
		icon.ZIndex = 11
		text(tube, "Name", boost.name, C.White, 0.05, 0.72, 0.9, 0.1, nil, 10)
		local left = text(tube, "Left", "", look.light, 0.05, 0.835, 0.9, 0.1, nil, 10)
		GuildKit.veil(tube, 13, function()
			picked = { kind = "Boost", boost = boost }
			update()
		end)
		tubes[boost.id] = { card = tube, fill = fill, icon = icon, left = left, boost = boost }
	end

	-- What the picked one does.
	local bar = GuildTheme.card("Picked", at(0.035, 0.78), at(0.93, 0.185), frame, 6)
	local icon = GuildKit.icon(bar, "Icon", "", 0.065, 0.5, 0.68)
	local name = text(bar, "Name", "", LOOK.Gold, 0.13, 0.13, 0.52, 0.27, LEFT)
	local now = text(bar, "Now", "", C.White, 0.13, 0.46, 0.55, 0.19, LEFT)
	local following = text(bar, "Next", "", C.EmeraldLight, 0.13, 0.69, 0.55, 0.19, LEFT)
	local button = MoreKit.button("Act", "", at(0.7, 0.18), at(0.28, 0.62), bar, "Green", 10)
	local act: (() -> ())? = nil
	local reason = ""
	button.root.Activated:Connect(function()
		if act then
			SoundPlayer.play("ui_click")
			act()
		else
			SoundPlayer.play("ui_error")
			context.toast(reason, false)
		end
	end)
	local function set(label: string, color: MoreKit.ButtonColor, does: (() -> ())?, why: string)
		act, reason = does, why
		button.setText(label)
		button.setPalette(MoreKit.PALETTES[color])
	end

	local function showPerk(perk: GuildConfig.Perk)
		local guild, me = context.guild, context.me()
		if guild == nil then
			return
		end
		local rank = math.min(guild.perks[perk.id] or 0, perk.most)
		icon.Image = PERK_ICONS[perk.id]
		name.Text = perk.name
		now.Text = if rank > 0 then `NOW: {GuildText.perk(perk, rank)}` else "NOT UPGRADED YET"
		following.Text = if rank < perk.most then `NEXT: {GuildText.perk(perk, rank + 1)}` else ""
		if rank >= perk.most then
			set("MAXED", "Slate", nil, "ALREADY AT ITS HIGHEST")
		elseif me == nil or not GuildRules.manages(me.role) then
			set("LEADER & OFFICERS", "Slate", nil, "ONLY THE LEADER AND OFFICERS UPGRADE")
		elseif GuildRules.points(guild.xp, guild.perks) <= 0 then
			set("NO POINTS", "Slate", nil, "YOUR GUILD GETS A POINT EVERY LEVEL")
		else
			set("UPGRADE", "Gold", function()
				context.send("Perk", perk.id)
			end, "")
		end
	end
	local function showBoost(boost: GuildConfig.Boost)
		local guild, view = context.guild, context.view
		if guild == nil or view == nil then
			return
		end
		local minutes = GuildConfig.BOOST_SECONDS // 60
		local ends = (guild.boosts[boost.id] or 0) - context.now()
		icon.Image = BOOSTS[boost.id].icon
		name.Text = `{boost.name} BOOST`
		now.Text = `+{math.round(boost.share * 100)}% {boost.name} FOR THE WHOLE GUILD`
		following.Text = if ends > 0 then `{GuildKit.time(ends)} LEFT` else `RUNS FOR {minutes} MINUTES`
		local price = SuperheroTheme.withCommas(GuildConfig.BOOST_COST)
		if ends + GuildConfig.BOOST_SECONDS > GuildConfig.BOOST_MOST then
			set("FULL", "Slate", nil, "IT CAN'T RUN ANY LONGER")
		elseif view.gems < GuildConfig.BOOST_COST then
			set(`{price} GEMS`, "Slate", nil, "NOT ENOUGH GEMS")
		else
			set(`{price} GEMS`, "Green", function()
				context.ask({
					title = "BOOST THE GUILD?",
					text = `+{minutes} MIN OF {boost.name}\nFOR {price} OF YOUR GEMS`,
					yes = "BOOST",
					danger = false,
					onYes = function()
						context.send("Boost", boost.id)
					end,
				})
			end, "")
		end
	end

	local function clock()
		local guild = context.guild
		if guild == nil then
			return
		end
		local time = context.now()
		for id, tube in tubes do
			local ends = math.max((guild.boosts[id] or 0) - time, 0)
			local on = ends > 0
			-- Full with an hour; a boost that just began still shows.
			tube.fill.Size = at(1, if on then math.clamp(ends / 3600, 0.12, 1) else 0)
			tube.icon.ImageTransparency = if on then 0 else 0.45
			tube.left.Text = if on then GuildKit.time(ends) else "OFF"
			tube.left.TextColor3 = if on then BOOSTS[id].light else LOOK.Soft
		end
		if picked.kind == "Boost" then
			showBoost(picked.boost)
		end
	end
	update = function()
		local guild = context.guild
		if guild == nil then
			return
		end
		local free = GuildRules.points(guild.xp, guild.perks)
		points.Text = `{free} POINT{if free == 1 then "" else "S"} TO SPEND`
		points.TextColor3 = if free > 0 then C.EmeraldLight else LOOK.Soft
		for id, node in nodes do
			local rank = guild.perks[id] or 0
			for index, pip in node.pips do
				pip.BackgroundColor3 = if index <= rank then C.EmeraldLight else LOOK.Pit
			end
			GuildTheme.trim(node.card, picked.kind == "Perk" and picked.perk.id == id)
		end
		for id, tube in tubes do
			GuildTheme.trim(tube.card, picked.kind == "Boost" and picked.boost.id == id)
		end
		if picked.kind == "Perk" then
			showPerk(picked.perk)
		end
		clock()
	end
	return { frame = frame, room = "Lab", update = update, clock = clock }
end

return LabRoom
