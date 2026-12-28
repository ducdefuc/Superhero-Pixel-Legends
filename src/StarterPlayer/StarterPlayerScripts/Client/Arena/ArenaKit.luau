--!strict
-- The pieces the arena's pages share (docs/ARENA.md): text and pictures, heroes standing or as tiles, rank
-- crests, prizes and times, on SuperheroTheme's kit in the arena's look (ArenaTheme).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local ArenaConfig = require(ReplicatedStorage.Features.Arena.ArenaConfig)
local ArenaTeams = require(ReplicatedStorage.Features.Arena.ArenaTeams)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local TeamSlots = require(ReplicatedStorage.Features.Heroes.TeamSlots)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local IdleSprite = require(script.Parent.Parent.UI.IdleSprite)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local ArenaTheme = require(script.Parent.ArenaTheme)

local C = SuperheroTheme.COLORS
local LOOK = ArenaTheme.COLORS
local at = UDim2.fromScale
-- How tall a usual hero's sheet draws them, and how much taller than that a big one may stand.
local USUAL_HERO = 192
local TALLEST = 1.22

export type TeamKind = "Attack" | "Defense"

-- Another player to look at closely, from FIGHT or the LADDER (PlayerWindow).
export type Scouted = {
	card: ArenaTeams.Card,
	-- Their points this season, nil if they haven't played in it.
	points: number?,
	-- A rival who can be fought: which one of the three, and what starts the fight.
	rival: { index: number, fight: () -> () }?,
}

-- What every page gets: the latest save view and arena state, and the ways to act.
export type Context = {
	view: PlayerDataTypes.PlayerView?,
	state: ArenaTeams.State?,
	-- Asks the server for something (the Arena remote).
	send: (action: string, value: any?, extra: any?) -> (),
	-- The server's arena time, in seconds.
	now: () -> number,
	-- Whether fights start on AUTO.
	auto: boolean,
	setAuto: (on: boolean) -> (),
	toast: (text: string, good: boolean) -> (),
	-- Opens the tickets for Robux (TicketsWindow).
	getTickets: () -> (),
	-- The tickets there are, the bought ones and the event's too.
	tickets: () -> number,
	-- Open the windows over the arena: a team's editor (TeamEditor), another player's team (PlayerWindow), the season's
	-- skin (SkinWindow) and what's in the Monday chest (ChestWindow).
	editTeam: (kind: TeamKind) -> (),
	showPlayer: (player: Scouted) -> (),
	showSkin: () -> (),
	showChest: () -> (),
	-- A button that needs a gamepass was pressed without it.
	offerPass: (passId: string) -> (),
	-- The window's scale, for lists that measure themselves.
	scale: UIScale,
}

-- A page is built once. `update` shows new data; `clock` runs twice a second while the page shows, `animate` several
-- times a second with the seconds gone by; `opened` when it's picked.
export type Page = {
	frame: Frame,
	update: () -> (),
	clock: (() -> ())?,
	animate: ((elapsed: number) -> ())?,
	opened: (() -> ())?,
}

-- A window over the arena. `update` shows new data (`show` calls it too) and `animate` runs several times a second
-- while it's open.
export type Window = {
	content: Frame,
	titleLabel: TextLabel,
	scale: UIScale,
	show: () -> (),
	hide: () -> (),
	isOpen: () -> boolean,
	update: (() -> ())?,
	animate: ((elapsed: number) -> ())?,
}

export type HeroTile = {
	frame: Frame,
	show: (hero: PlayerDataTypes.CardHero?) -> (),
}

-- A hero standing in a scene.
export type Figure = {
	holder: Frame,
	show: (hero: PlayerDataTypes.CardHero?) -> (),
	animate: (elapsed: number) -> (),
}

local ArenaKit = {}

-- A team's heroes by the place they stand in.
function ArenaKit.heroesByPlace(team: ArenaTeams.Team?): { [number]: PlayerDataTypes.CardHero }
	local heroes: { [number]: PlayerDataTypes.CardHero } = {}
	for _, placed in if team then team.heroes else {} do
		heroes[placed.slot] = placed.hero
	end
	return heroes
end

ArenaKit.LEFT = Enum.TextXAlignment.Left
ArenaKit.RIGHT = Enum.TextXAlignment.Right

ArenaKit.TIERS = {
	Safe = { label = "SAFE", light = C.EmeraldLight, deep = C.EmeraldDeep },
	Even = { label = "EVEN", light = C.GoldLight, deep = C.AmberDeep },
	Risky = { label = "RISKY", light = C.CrimsonLight, deep = C.CrimsonDeep },
} :: { [string]: { label: string, light: Color3, deep: Color3 } }

function ArenaKit.text(
	parent: Instance,
	name: string,
	content: string,
	color: Color3,
	x: number,
	y: number,
	w: number,
	h: number,
	align: Enum.TextXAlignment?,
	z: number?
): TextLabel
	return SuperheroTheme.text(name, content, color, at(x, y), at(w, h), parent, {
		align = align,
		strokeThickness = 1.5,
		zIndex = z or 9,
	})
end

-- A square picture around (x, y), `h` of its parent's height.
function ArenaKit.icon(
	parent: Instance,
	name: string,
	image: string,
	x: number,
	y: number,
	h: number,
	z: number?
): ImageLabel
	local made = SuperheroTheme.icon(name, image, at(x, y), at(h, h), parent, false)
	made.AnchorPoint = Vector2.new(0.5, 0.5)
	made.SizeConstraint = Enum.SizeConstraint.RelativeYY
	made.ZIndex = z or 9
	return made
end

-- A button over the whole of `parent`, which lights up a little under the mouse.
function ArenaKit.veil(parent: GuiObject, z: number, onTap: () -> ()): TextButton
	local made = MenuKit.blankButton("Tap", C.White, at(0, 0), at(1, 1), parent)
	made.BackgroundTransparency = 1
	made.ZIndex = z
	made.MouseEnter:Connect(function()
		made.BackgroundTransparency = 0.92
	end)
	made.MouseLeave:Connect(function()
		made.BackgroundTransparency = 1
	end)
	made.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onTap()
	end)
	return made
end

-- A window over the arena in its look, hidden until `show`. `onClose`: the player closed it (X, or a tap beside it).
function ArenaKit.window(layer: Frame, name: string, title: string, size: UDim2, onClose: (() -> ())?): Window
	local modal = SuperheroTheme.modal({ name = name, title = title, parent = layer, size = size })
	modal.shade.ZIndex = 40
	ArenaTheme.dress(modal)
	local function hide()
		modal.shade.Visible = false
	end
	local function close()
		SoundPlayer.play("ui_modal_close")
		hide()
		if onClose then
			onClose()
		end
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	local window: Window
	window = {
		content = modal.content,
		titleLabel = modal.titleLabel,
		scale = modal.panelScale,
		show = function()
			if window.update then
				window.update()
			end
			modal.shade.Visible = true
			modal.panelScale.Scale = 0.92
			TweenService:Create(modal.panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Back), { Scale = 1 }):Play()
			SoundPlayer.play("ui_modal_open")
		end,
		hide = hide,
		isOpen = function(): boolean
			return modal.shade.Visible
		end,
		update = nil,
		animate = nil,
	}
	return window
end

-- A hero's head in its rarity's frame, with its origin on the corner and its level below unless it's `plain`. Nobody:
-- an empty tile.
function ArenaKit.heroTile(
	parent: Instance,
	name: string,
	position: UDim2,
	size: UDim2,
	z: number,
	plain: boolean?
): HeroTile
	local frame = MenuKit.frame(name, C.White, position, size, parent)
	frame.ZIndex = z
	SuperheroTheme.gradient(frame, LOOK.StoneTop, LOOK.Pit, 90)
	local trim = SuperheroTheme.cardBevel(frame, UiIcons.Slices.Raid.Steel, z + 2, 0.3)
	local art = MenuKit.portrait("Art", at(0.07, 0.06), at(0.86, 0.86), frame, false)
	art.ZIndex = z + 1
	local origin = SuperheroTheme.icon("Origin", "", at(-0.04, -0.04), at(0.42, 0.42), frame, false)
	origin.SizeConstraint = Enum.SizeConstraint.RelativeXX
	origin.ZIndex = z + 3
	local level = ArenaKit.text(frame, "Level", "", C.White, 0.3, 0.74, 0.66, 0.24, ArenaKit.RIGHT, z + 3)
	origin.Visible, level.Visible = not plain, not plain
	local function show(hero: PlayerDataTypes.CardHero?)
		local definition = if hero then HeroDefinitions[hero.heroId] else nil
		if hero == nil or definition == nil then
			art.Image, origin.Image, level.Text = "", "", ""
			SuperheroTheme.rarityTrim(trim, nil)
			return
		end
		local sprite = HeroArt.of(hero.heroId, hero.ascended, hero.skin)
		art.Image = if sprite then sprite.icon.image else ""
		origin.Image = UiIcons.Origins[definition.origin] or ""
		level.Text = tostring(hero.level)
		SuperheroTheme.rarityTrim(trim, definition.rarity)
	end
	show(nil)
	return { frame = frame, show = show }
end

-- A hero standing with their feet at (x, feet), in the light of their rarity. `height`: a usual hero's, as a share of
-- the parent's width, so four side by side always fit.
function ArenaKit.figure(
	parent: Instance,
	name: string,
	x: number,
	feet: number,
	height: number,
	z: number,
	mirrored: boolean,
	phase: number
): Figure
	local sprite = IdleSprite.make(name, parent, at(x, feet), at(0, 0), z, mirrored, 0, 0, phase, C.White)
	sprite.holder.AnchorPoint = Vector2.new(0.5, 1)
	sprite.holder.SizeConstraint = Enum.SizeConstraint.RelativeXX
	return {
		holder = sprite.holder,
		show = function(hero: PlayerDataTypes.CardHero?)
			local definition = if hero then HeroDefinitions[hero.heroId] else nil
			local art = if hero then HeroArt.of(hero.heroId, hero.ascended, hero.skin) else nil
			sprite.holder.Visible = definition ~= nil and art ~= nil
			if hero == nil or definition == nil or art == nil then
				IdleSprite.setHero(sprite, nil)
				return
			end
			local grow = math.min(height / USUAL_HERO, height * TALLEST / art.bodySize.Y)
			sprite.holder.Size = at(art.cellSize.X * grow, art.cellSize.Y * grow)
			local rarity = C.Rarity[definition.rarity] or C.White
			IdleSprite.setHero(sprite, HeroArt.id(hero.heroId, hero.ascended, hero.skin), rarity)
		end,
		animate = function(elapsed: number)
			IdleSprite.tick(sprite, elapsed)
		end,
	}
end

-- A team's places side by side across `size`, back to front, so the front stands nearest the enemy as in the
-- fight. `plain`: only their heads (heroTile).
function ArenaKit.teamRow(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	z: number,
	mirrored: boolean?,
	plain: boolean?
): (team: ArenaTeams.Team?) -> ()
	local row = MoreKit.frame("Team", position, size, parent, z)
	local gap = 0.03
	local width = (1 - gap * (TeamSlots.SIZE - 1)) / TeamSlots.SIZE
	local tiles: { HeroTile } = {}
	for slot = 1, TeamSlots.SIZE do
		local column = if mirrored then slot - 1 else TeamSlots.SIZE - slot
		tiles[slot] =
			ArenaKit.heroTile(row, TeamSlots.SHORT[slot], at(column * (width + gap), 0), at(width, 1), z + 1, plain)
		local square = Instance.new("UIAspectRatioConstraint")
		square.AspectRatio = 1
		square.Parent = tiles[slot].frame
	end
	return function(team: ArenaTeams.Team?)
		local heroes = ArenaKit.heroesByPlace(team)
		for slot, tile in tiles do
			tile.show(heroes[slot])
		end
	end
end

-- A rank's crest. Returns the way to show another rank, or one that isn't reached yet (as a dark shape).
function ArenaKit.rankBadge(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	z: number
): (ImageLabel, (place: number, away: boolean?) -> ())
	local crest = ArenaTheme.picture("Rank", "", position, size, parent, z)
	local square = Instance.new("UIAspectRatioConstraint")
	square.AspectRatio = 1
	square.Parent = crest
	return crest,
		function(place: number, away: boolean?)
			crest.Image = UiIcons.Arena.Ranks[math.clamp(place, 1, #ArenaConfig.RANKS)]
			crest.ImageColor3 = if away then Color3.fromRGB(96, 78, 90) else C.White
		end
end

export type PrizePart = { icon: string, amount: string, name: string }

-- What a prize holds, in a fixed order.
function ArenaKit.prizeParts(prize: ArenaConfig.Prize): { PrizePart }
	local parts: { PrizePart } = {}
	local function add(count: number?, icon: string, name: string)
		if count and count > 0 then
			table.insert(parts, { icon = icon, amount = SuperheroTheme.withCommas(count), name = name })
		end
	end
	if prize.skin then
		-- A skin that was really given shows itself; the promise of one (rankReward) is a star.
		local skin = SkinDefinitions[prize.skin]
		local sprite = if skin then SpriteSheets.heroes[skin.art] else nil
		local icon = if sprite and sprite.icon then sprite.icon.image else UiIcons.SecretStar
		table.insert(parts, { icon = icon, amount = "1", name = "SEASON SKIN" })
	end
	add(prize.mythicTokens, UiIcons.MythicToken, "MYTHIC TOKENS")
	add(prize.luckyRecruits, UiIcons.LuckyRecruit, "LUCKY RECRUITS")
	add(prize.eggs, UiIcons.Pets.EggIcon, "PET EGGS")
	add(prize.emblemTokens, UiIcons.Emblem, "EMBLEM TOKENS")
	add(prize.largeScrolls, UiIcons.Scrolls.large, "LARGE SCROLLS")
	add(prize.ore, UiIcons.Ore, "ORE")
	add(prize.gems, UiIcons.Gem, "GEMS")
	add(prize.tokens, UiIcons.Arena.Token, "ARENA TOKENS")
	return parts
end

-- What reaching a rank gives, with the season's skin for the last one.
function ArenaKit.rankReward(place: number): ArenaConfig.Prize
	local prize = table.clone(ArenaConfig.RANKS[place].reward)
	if place == #ArenaConfig.RANKS then
		prize.skin = "Season"
	end
	return prize
end

-- What stands beside a prize's picture.
local function amountOf(part: PrizePart): string
	return if part.name == "SEASON SKIN" then "SKIN" else part.amount
end

-- A prize as pictures with their amounts, left to right.
function ArenaKit.prizeStrip(
	parent: Instance,
	prize: ArenaConfig.Prize,
	position: UDim2,
	size: UDim2,
	z: number,
	center: boolean?
): Frame
	local strip = MoreKit.frame("Prize", position, size, parent, z)
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = if center then Enum.HorizontalAlignment.Center else Enum.HorizontalAlignment.Left
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = strip
	local parts = ArenaKit.prizeParts(prize)
	local width = 1 / math.max(#parts, 3)
	for index, part in parts do
		local item = MoreKit.frame(`Part{index}`, UDim2.new(), at(width, 1), strip, z)
		item.LayoutOrder = index
		local icon = SuperheroTheme.icon("Icon", part.icon, at(0, 0.5), at(0.5, 0.8), item)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.ZIndex = z + 1
		ArenaKit.text(item, "Amount", amountOf(part), C.OffWhite, 0.42, 0.22, 0.55, 0.56, ArenaKit.LEFT, z + 1)
	end
	return strip
end

-- A prize as rows from the top down, a picture and its amount in each, `rows` of them (or all, if
-- there are more) to the frame's height.
function ArenaKit.prizeColumn(
	parent: Instance,
	prize: ArenaConfig.Prize,
	position: UDim2,
	size: UDim2,
	rows: number,
	z: number
)
	local column = MoreKit.frame("Prize", position, size, parent, z)
	local parts = ArenaKit.prizeParts(prize)
	local share = 1 / math.max(rows, #parts)
	for index, part in parts do
		local row = MoreKit.frame(`Part{index}`, at(0, (index - 1) * share), at(1, 0.94 * share), column, z)
		local icon = SuperheroTheme.icon("Icon", part.icon, at(0.25, 0.5), at(1, 1), row, false)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.SizeConstraint = Enum.SizeConstraint.RelativeYY
		icon.ZIndex = z + 1
		ArenaKit.text(row, "Amount", amountOf(part), LOOK.Sand, 0.47, 0.14, 0.52, 0.72, ArenaKit.LEFT, z + 1)
	end
end

-- Seconds as "12D 4H", or as MoreKit has them under a day.
function ArenaKit.time(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	if total >= ArenaConfig.DAY then
		return `{total // ArenaConfig.DAY}D {total % ArenaConfig.DAY // 3600}H`
	end
	return MoreKit.duration(total)
end

-- How long ago, in words: "5M AGO".
function ArenaKit.ago(seconds: number): string
	local total = math.max(0, math.floor(seconds))
	if total < 60 then
		return "JUST NOW"
	elseif total < 3600 then
		return `{total // 60}M AGO`
	elseif total < ArenaConfig.DAY then
		return `{total // 3600}H AGO`
	end
	return `{total // ArenaConfig.DAY}D AGO`
end

return ArenaKit
