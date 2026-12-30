--!strict
-- The guild's own tower, cut open (docs/GUILDS.md): every room is a page of the guild, with what goes on in it on its
-- sign's line and a red dot when something waits there. On the roof stands the signal: lit once a day by each member,
-- it throws the guild's emblem on the sky.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildPatrols = require(ReplicatedStorage.Features.Guild.GuildPatrols)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local ART = UiIcons.Guild
local at = UDim2.fromScale
local text = GuildKit.text

-- The tower on the screen: its left side and width, the roof, and the two storeys with a slab between them.
local X, WIDTH = 0.096, 0.808
local WALL = 0.006
local ROOF_Y, ROOF_H = 0.318, 0.034
local UPPER_Y, STOREY = 0.352, 0.292
local SLAB_H = 0.018
local LOWER_Y = UPPER_Y + STOREY + SLAB_H
local FOOT_Y = LOWER_Y + STOREY
-- Where members stand in the hall, by who leads: beside the banner first.
local PLACES = { 0.33, 0.67, 0.21, 0.79, 0.09, 0.91 }

type Room = {
	frame: Frame,
	status: TextLabel,
	dot: ImageLabel,
}

local Headquarters = {}

function Headquarters.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.page("Headquarters", parent)

	-- The guild itself, top left: its name and level. A tap opens the level's rewards.
	local plaque = GuildTheme.card("Plaque", at(0.02, 0.025), at(0.3, 0.135), frame, 8)
	GuildKit.underTopbar(frame, plaque)
	local name = text(plaque, "Name", "", C.White, 0.05, 0.13, 0.9, 0.36, nil, 10)
	local level = SuperheroTheme.meter({
		name = "Level",
		position = at(0.05, 0.54),
		size = at(0.9, 0.32),
		parent = plaque,
		fillLight = LOOK.Gold,
		fillMain = C.GoldDeep,
		text = "",
		zIndex = 10,
	})
	GuildKit.veil(plaque, 13, function()
		context.go("Level")
	end)
	local levelDot = GuildKit.dot(plaque, 0.985, 0.08, 14)

	-- The roof and its signal.
	local signal = MoreKit.frame("Signal", at(0, 0), at(1, 1), frame, 6)
	local beam = GuildTheme.picture("Beam", ART.Beam, at(0.5, 0.205), at(0.17, 0.2), signal, 6, Enum.ScaleType.Stretch)
	beam.AnchorPoint = Vector2.new(0.5, 1)
	local spot = GuildTheme.picture("Spot", ART.Spot, at(0.5, 0.1), at(0.19, 0.19), signal, 7)
	spot.AnchorPoint = Vector2.new(0.5, 0.5)
	local _, showEmblem = GuildTheme.emblem(spot, 0.5, 0.5, 0.72, 8)
	local projector = GuildTheme.picture("Projector", ART.Projector, at(0.5, ROOF_Y + 0.006), at(0.12, 0.135), frame, 8)
	projector.AnchorPoint = Vector2.new(0.5, 1)
	local lit = text(frame, "Lit", "", LOOK.Words, 0.57, 0.262, 0.2, 0.04, GuildKit.LEFT, 9)
	local light = MoreKit.button("Light", "LIGHT THE SIGNAL", at(0.36, 0.06), at(0.28, 0.105), frame, "Green", 12)
	light.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.send("Light")
	end)

	-- The tower: a dark shell with the rooms in it.
	local shell = GuildTheme.plate(
		"Shell",
		at(X - WALL, UPPER_Y - 0.004),
		at(WIDTH + 2 * WALL, FOOT_Y - UPPER_Y + 0.012),
		frame,
		6
	)
	SuperheroTheme.stroke(shell, C.Ink, 3)
	local roof = GuildTheme.picture("Roof", ART.Roof, at(X - 0.018, ROOF_Y), at(WIDTH + 0.036, ROOF_H), frame, 9)
	local slab = GuildTheme.picture("Slab", ART.Slab, at(X - WALL, 0), at(WIDTH + 2 * WALL, SLAB_H), frame, 9)
	slab.Position = at(X - WALL, UPPER_Y + STOREY)
	for picture, share in { [roof] = 0.0575, [slab] = 0.052 } do
		picture.ScaleType = Enum.ScaleType.Tile
		picture.TileSize = at(share, 1)
	end
	local foot = GuildTheme.picture("Foot", ART.Slab, at(X - 0.018, FOOT_Y), at(WIDTH + 0.036, 0.024), frame, 9)
	foot.ScaleType = Enum.ScaleType.Tile
	foot.TileSize = at(0.052, 1)

	local function room(id: string, title: string, x: number, width: number, y: number, page: GuildKit.PageName): Room
		local made = MoreKit.frame(id, at(X + x * WIDTH, y), at(width * WIDTH, STOREY), frame, 7)
		made.ClipsDescendants = true
		GuildTheme.picture("Picture", ART.Rooms[id], at(0, 0), at(1, 1), made, 7, Enum.ScaleType.Crop)
		-- Its name on top, and what goes on in it on a dark strip at its foot.
		local strip = MoreKit.frame("Strip", at(0, 0.83), at(1, 0.17), made, 11)
		strip.BackgroundColor3 = C.Ink
		strip.BackgroundTransparency = 0.25
		local status = text(strip, "Status", "", LOOK.Words, 0.03, 0.14, 0.94, 0.7, nil, 12)
		-- As big on the narrow rooms as on the wide ones.
		local signWidth = math.min(0.145 / (width * WIDTH), 0.86)
		local sign = GuildTheme.sign(at(0.5 - signWidth / 2, 0.015), at(signWidth, 0.19), made, 12)
		text(sign, "Name", title, C.White, 0.07, 0.19, 0.86, 0.6, nil, 13)
		local edge = MoreKit.frame("Edge", at(0, 0), at(1, 1), made, 14)
		SuperheroTheme.stroke(edge, C.Ink, 3).LineJoinMode = Enum.LineJoinMode.Miter
		GuildKit.veil(made, 15, function()
			context.go(page)
		end)
		return { frame = made, status = status, dot = GuildKit.dot(made, 0.955, 0.09, 16) }
	end
	local war = room("War", "WAR ROOM", 0, 0.328, UPPER_Y, "War")
	local lab = room("Lab", "LAB", 0.336, 0.328, UPPER_Y, "Lab")
	local trophy = room("Trophy", "GUILD PASS", 0.672, 0.328, UPPER_Y, "Trophy")
	local missions = room("Missions", "MISSIONS", 0, 0.264, LOWER_Y, "Missions")
	local hall = room("Hall", "MEMBERS", 0.272, 0.456, LOWER_Y, "Hall")
	local vault = room("Vault", "SHOP", 0.736, 0.264, LOWER_Y, "Vault")

	local boss = GuildKit.figure(war.frame, 0.5, 0.79, 0.3, 8, true, 0.1)
	local bossShown = ""
	-- The pass's two big rewards in the cases.
	local showHero = GuildKit.prizeCase(trophy.frame, at(0.095, 0.17), at(0.266, 0.59), 0.92, 8)
	local showSkin = GuildKit.prizeCase(trophy.frame, at(0.639, 0.17), at(0.266, 0.59), 0.92, 8)
	local banner, showBanner = GuildTheme.banner(at(0.5, 0.2), at(0.3, 0.55), hall.frame, 8)
	banner.AnchorPoint = Vector2.new(0.5, 0)
	local people: { GuildKit.Figure } = {}
	for index, x in PLACES do
		people[index] = GuildKit.figure(hall.frame, x, 0.86, 0.15, 9, x > 0.5, index * 0.23)
	end

	local glow = 0
	local patrolsBack = 0
	local update: () -> ()
	local function clock()
		local guild = context.guild
		if guild == nil then
			return
		end
		local now = context.now()
		-- A patrol can come home while this page is open.
		local view = context.view
		local back = if view then GuildPatrols.waiting(view.guild.patrols, now) else 0
		if back ~= patrolsBack then
			patrolsBack = back
			update()
			return
		end
		-- So can the next boss.
		local live = context.live()
		local this = GuildBoss.coming(now, live, 0)
		local key = `{this.id} {live}`
		if key ~= bossShown then
			bossShown = key
			boss.showEnemy(this.id, not live)
		end
		local running = 0
		for _, ends in guild.boosts do
			running += if ends > now then 1 else 0
		end
		local points = GuildRules.points(guild.xp, guild.perks)
		local me = context.me()
		lab.status.Text = if points > 0
				and me
				and GuildRules.manages(me.role)
			then `{points} UPGRADE POINT{if points == 1 then "" else "S"}`
			elseif running > 0 then `{running} BOOST{if running == 1 then "" else "S"} RUNNING`
			else "UPGRADES & BOOSTS"
		lab.dot.Visible = points > 0 and me ~= nil and GuildRules.manages(me.role)
	end

	function update()
		local view, guild = context.view, context.guild
		if view == nil or guild == nil then
			return
		end
		local part, live, now = view.guild, context.live(), context.now()
		local season = GuildRules.clock(now)
		local waiting = GuildClaims.waiting(part, guild, live, now)
		local card = guild.card
		name.Text = card.name
		local reached, into, need = GuildRules.level(guild.xp)
		local most = reached >= GuildConfig.LEVEL_MOST
		level.setValue(if most then 1 else into / need)
		if level.label then
			level.label.Text = if most
				then `LEVEL {reached}`
				else `LEVEL {reached}   {SuperheroTheme.withCommas(into)}/{SuperheroTheme.withCommas(need)} VALOR`
		end
		levelDot.Visible = false
		for _, milestone in GuildConfig.MILESTONES do
			if GuildClaims.milestone(part, guild, milestone.level).ready then
				levelDot.Visible = true
			end
		end

		-- The signal burns once this member lit it.
		light.root.Visible = waiting.signal
		signal.Visible = not waiting.signal
		local color = GuildTheme.bright(card.banner.cloth)
		beam.ImageColor3, spot.ImageColor3 = color, color
		showEmblem(card.banner)
		showBanner(card.banner)
		lit.Text = `{guild.lit}/{card.members} LIT TODAY`

		war.status.Text = if live
			then `LV {guild.boss.level}  •  {math.ceil(guild.boss.hp / guild.boss.maxHp * 100)}% HP`
			else GuildKit.closed(now)
		war.dot.Visible = waiting.boss > 0
		local tier = (GuildClaims.tier(if part.season == season.season then part.valor else 0))
		trophy.status.Text = if live then `TIER {tier}/{GuildClaims.TIERS}` else GuildKit.closed(now)
		trophy.dot.Visible = waiting.pass > 0
		-- What isn't drawn yet is a dark shape.
		local rewards = GuildRules.season(season.season)
		local skin = SkinDefinitions[rewards.skin]
		local heroArt, skinArt = SpriteSheets.heroes[rewards.hero], if skin then SpriteSheets.heroes[skin.art] else nil
		showHero(if heroArt then heroArt.card.image else ART.SecretHero)
		showSkin(if skinArt then skinArt.card.image else ART.SecretSkin, if skinArt then rewards.skinGrow else nil)

		local done, all = 0, 0
		for _, daily in GuildClaims.dailies(live) do
			all += 1
			done += if GuildClaims.daily(part, daily, season.day).claimed then 1 else 0
		end
		missions.status.Text = if waiting.patrols > 0
			then "YOUR PATROL IS BACK!"
			elseif done >= all then "TODAY'S ARE DONE"
			else `{done}/{all} DONE TODAY`
		local ready = 0
		for _, daily in GuildClaims.dailies(live) do
			ready += if GuildClaims.daily(part, daily, season.day).ready then 1 else 0
		end
		for _, weekly in GuildConfig.WEEKLY do
			ready += if GuildClaims.weekly(part, guild, weekly, season.week).ready then 1 else 0
		end
		missions.dot.Visible = ready + waiting.patrols > 0
		local online = 0
		for _, member in guild.members do
			online += if member.online then 1 else 0
		end
		hall.status.Text = `{card.members}/{card.slots} MEMBERS  •  {online} ONLINE`
		hall.dot.Visible = #guild.requests > 0
		vault.status.Text = `{SuperheroTheme.withCommas(part.tokens)} TOKENS`
		for index, figure in people do
			local member = guild.members[index]
			figure.showHero(if member then member.icon else nil)
		end
		clock()
	end

	return {
		frame = frame,
		update = update,
		clock = clock,
		animate = function(elapsed: number)
			boss.animate(elapsed)
			for _, figure in people do
				figure.animate(elapsed)
			end
			-- The light flickers a little.
			glow = 0.5 + 0.5 * math.sin(elapsed * 2.2)
			beam.ImageTransparency = 0.25 + 0.15 * glow
			spot.ImageTransparency = 0.1 + 0.08 * glow
		end,
	}
end

return Headquarters
