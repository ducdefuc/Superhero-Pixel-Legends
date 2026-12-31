--!strict
-- The pieces the guild's pages share (docs/GUILDS.md): what every page gets, windows, prizes, players and figures, in
-- the guilds' look (GuildTheme). Plain text, pictures and times are the arena's (ArenaKit).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EnemyDefinitions = require(ReplicatedStorage.Features.Enemies.EnemyDefinitions)
local GuildBag = require(ReplicatedStorage.Features.Guild.GuildBag)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
local GuildTypes = require(ReplicatedStorage.Features.Guild.GuildTypes)
local HeroArt = require(ReplicatedStorage.Features.Sprites.HeroArt)
local HeroDefinitions = require(ReplicatedStorage.Features.Heroes.HeroDefinitions)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local ArenaKit = require(script.Parent.Parent.Arena.ArenaKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local PixelCanvas = require(script.Parent.Parent.UI.PixelCanvas)
local PlayerPortrait = require(script.Parent.Parent.UI.PlayerPortrait)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildTheme = require(script.Parent.GuildTheme)

type CardIcon = PlayerDataTypes.CardIcon
type Prize = GuildConfig.Prize

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
-- How tall a usual hero's sheet draws them, and how much taller than that a big one may stand.
local USUAL_HERO = 192
local TALLEST = 1.22
local FRAME_TIME = 0.42
-- How much of a figure in the shadows shows.
local IN_SHADOW = Color3.fromRGB(78, 70, 108)
-- A prize's amount: a digit's width for its height, the text's height and the air behind it for the picture's.
local DIGIT_WIDTH = 0.62
local AMOUNT_HEIGHT = 0.92
local PART_GAP = 0.3

export type PageName =
	"Skyline"
	| "Found"
	| "Headquarters"
	| "War"
	| "Missions"
	| "Level"
	| "Lab"
	| "Vault"
	| "Trophy"
	| "Hall"

-- What every page gets: the latest save view and guild, and the ways to act.
export type Context = {
	view: PlayerDataTypes.PlayerView?,
	guild: GuildTypes.View?,
	-- The Guild remote.
	send: (action: string, value: any?, extra: any?) -> (),
	-- The server's time, in seconds.
	now: () -> number,
	-- Whether the boss and the pass are open for this player.
	live: () -> boolean,
	-- The player in their guild.
	me: () -> GuildTypes.MemberView?,
	toast: (text: string, good: boolean) -> (),
	-- `tab`: which of the page's tabs, for one that has some.
	go: (page: PageName, tab: number?) -> (),
	ask: (question: Question) -> (),
	-- Windows over the pages.
	inspect: (id: string) -> (),
	manage: (userId: number) -> (),
	showRequests: () -> (),
	showInvites: () -> (),
	showLog: () -> (),
	showSettings: () -> (),
	showLadder: () -> (),
	showBoss: () -> (),
	-- What VALOR is and how to earn it; what ELITE gives.
	showValor: () -> (),
	showElite: () -> (),
	-- Boss tickets, for Robux.
	showTickets: () -> (),
	-- What's in a loot bag, and OPEN.
	showBag: (bagId: string) -> (),
	-- Whether Roblox keeps paid random items from this player.
	restricted: () -> boolean,
	-- The banner designer for the guild there is.
	changeBanner: () -> (),
	fight: () -> (),
	buyElite: () -> (),
	buyTickets: (packId: string) -> (),
	-- The shop at the VIP pass.
	buyVip: () -> (),
	-- BACK on the GUILD PASS: the headquarters, or the shop if its card led there.
	leavePass: () -> (),
	-- For lists that measure themselves.
	scale: UIScale,
}

-- "Are you sure": `yes` on the button, red with `danger`.
export type Question = { title: string, text: string, yes: string, danger: boolean, onYes: () -> () }

-- A page is built once. `update` shows new data; `clock` runs twice a second while the page shows, `animate` several
-- times a second with the seconds gone by; `opened` when it's picked.
export type Page = {
	frame: Frame,
	-- The room (UiIcons.Guild.Rooms) behind it, the night sky without one.
	room: string?,
	update: () -> (),
	clock: (() -> ())?,
	animate: ((elapsed: number) -> ())?,
	opened: (() -> ())?,
	tab: ((index: number) -> ())?,
}

export type Window = {
	content: Frame,
	titleLabel: TextLabel,
	scale: UIScale,
	show: () -> (),
	hide: () -> (),
	isOpen: () -> boolean,
	-- Shows new data; `show` calls it too.
	update: (() -> ())?,
}

local GuildKit = {}

GuildKit.LEFT = Enum.TextXAlignment.Left
GuildKit.RIGHT = Enum.TextXAlignment.Right
GuildKit.text = ArenaKit.text
GuildKit.icon = ArenaKit.icon
GuildKit.veil = ArenaKit.veil
GuildKit.time = ArenaKit.time
GuildKit.ago = ArenaKit.ago

function GuildKit.page(name: string, parent: Instance): Frame
	local frame = MoreKit.frame(name, at(0, 0), at(1, 1), parent, 5)
	frame.Visible = false
	return frame
end

-- Where BACK starts, right of Roblox's own buttons in the screen's top left corner, and how wide it is.
local BACK_WIDTH = 0.105
local function backLeft(width: number, clear: number): number
	return math.max(clear / width + 0.008, 0.02)
end

-- Keeps `object` right of those buttons. `page` fills the menu's canvas.
local function besideTopbar(page: Frame, object: GuiObject)
	local y = object.Position.Y
	PixelCanvas.onHudMetricsChanged(page, function(width: number, _, clear: number)
		object.Position = UDim2.new(UDim.new(backLeft(width, clear), 0), y)
	end)
end

-- For what stands right of BACK (a room's tabs): it gets narrower where BACK reaches it (on a phone).
function GuildKit.besideBack(page: Frame, object: GuiObject)
	local position, size = object.Position, object.Size
	PixelCanvas.onHudMetricsChanged(page, function(width: number, _, clear: number)
		local left = math.max(position.X.Scale, backLeft(width, clear) + BACK_WIDTH + 0.012)
		object.Position = at(left, position.Y.Scale)
		object.Size = at(position.X.Scale + size.X.Scale - left, size.Y.Scale)
	end)
end

-- For something too wide to stand beside those buttons: it goes under them where they reach it (on a phone).
function GuildKit.underTopbar(page: Frame, object: GuiObject)
	local position = object.Position
	PixelCanvas.onHudMetricsChanged(page, function(width: number, height: number, clear: number, bottom: number)
		local covered = clear / width > position.X.Scale
		local y = if covered then math.max(bottom / height + 0.012, position.Y.Scale) else position.Y.Scale
		object.Position = at(position.X.Scale, y)
	end)
end

-- A room's page: BACK on the left, the room's name in the middle (or its tabs, with an empty `title`), and room under
-- them for what's in it.
function GuildKit.room(parent: Frame, name: string, title: string, onBack: () -> ()): Frame
	local frame = GuildKit.page(name, parent)
	local back = MoreKit.button("Back", "BACK", at(0.02, 0.03), at(BACK_WIDTH, 0.085), frame, "Blue", 12)
	besideTopbar(frame, back.root)
	back.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onBack()
	end)
	if title ~= "" then
		local sign = GuildTheme.sign(at(0.35, 0.022), at(0.3, 0.1), frame, 8)
		GuildKit.text(sign, "Title", title, C.White, 0.08, 0.2, 0.84, 0.6, nil, 9)
	end
	return frame
end

-- How much of something the player has, left of the menu's X.
function GuildKit.purse(page: Frame, icon: string): (text: string) -> ()
	local back = GuildTheme.sign(at(0.755, 0.03), at(0.165, 0.085), page, 8, LOOK.Soft)
	return GuildKit.amount(back, icon, at(0.06, 0.14), at(0.88, 0.7), 9, LOOK.Gold)
end

-- A "?" that explains what it stands beside; as tall as `size` and square.
function GuildKit.help(parent: Instance, position: UDim2, size: UDim2, z: number, onTap: () -> ())
	local made = MoreKit.button("Help", "?", position, size, parent, "Blue", z)
	local shape = Instance.new("UIAspectRatioConstraint")
	shape.AspectRatio = 1
	shape.DominantAxis = Enum.DominantAxis.Height
	shape.AspectType = Enum.AspectType.ScaleWithParentSize
	shape.Parent = made.root
	made.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		onTap()
	end)
end

-- A box to type in.
function GuildKit.input(parent: Instance, hint: string, position: UDim2, size: UDim2, z: number, most: number): TextBox
	local wrap = GuildTheme.pit("Input", position, size, parent, z)
	SuperheroTheme.stroke(wrap, LOOK.Soft, 2)
	local box = Instance.new("TextBox")
	box.Name = "Box"
	box.BackgroundTransparency = 1
	box.Position = at(0.04, 0.16)
	box.Size = at(0.92, 0.68)
	box.Font = Enum.Font.Arcade
	box.Text = ""
	box.PlaceholderText = hint
	box.PlaceholderColor3 = LOOK.Soft
	box.TextColor3 = C.White
	box.TextScaled = true
	box.ClearTextOnFocus = false
	box.ZIndex = z + 1
	box.Parent = wrap
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local length = utf8.len(box.Text)
		if length and length > most then
			box.Text = box.Text:sub(1, (utf8.offset(box.Text, most + 1) or 1) - 1)
		end
	end)
	return box
end

function GuildKit.window(layer: Frame, name: string, title: string, size: UDim2, z: number?): Window
	local modal = SuperheroTheme.modal({ name = name, title = title, parent = layer, size = size })
	modal.shade.ZIndex = z or 40
	GuildTheme.dress(modal)
	-- A low window's title and X stay as big as a tall one's.
	local grow = math.clamp(0.7 / size.Y.Scale, 1, 1.6)
	local plaque = modal.titleLabel.Parent
	if grow > 1 and plaque and plaque:IsA("ImageLabel") then
		plaque.Size = at(0.36 * grow, 0.098 * grow)
		modal.closeButton.root.Size = at(0.105 * grow, 0.105 * grow)
		modal.closeButton.root.Position = at(1.02, -0.04 * grow)
	end
	local window: Window
	local function hide()
		modal.shade.Visible = false
	end
	local function close()
		SoundPlayer.play("ui_modal_close")
		hide()
	end
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Activated:Connect(close)
	window = {
		content = modal.content,
		titleLabel = modal.titleLabel,
		scale = modal.panelScale,
		show = function()
			if window.update then
				window.update()
			end
			if modal.shade.Visible then
				return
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
	}
	return window
end

-- The red dot on a corner.
function GuildKit.dot(parent: Instance, x: number, y: number, z: number): ImageLabel
	local dot = SuperheroTheme.icon("NotifyDot", UiIcons.NotifyBadge, at(x, y), UDim2.fromOffset(20, 20), parent, true)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.ZIndex = z
	dot.Visible = false
	return dot
end

-- Players ----------------------------------------------------------------------------------------------------------

-- A member's hero in a frame.
function GuildKit.portrait(parent: Instance, position: UDim2, size: UDim2, z: number): (icon: CardIcon?) -> ()
	local portrait = PlayerPortrait.create(position, size, parent, 0.2)
	portrait.root.ZIndex = z
	return function(icon: CardIcon?)
		portrait.show(icon, 0, 0)
	end
end

-- Someone standing in a room, with a light behind them.
export type Figure = {
	holder: Frame,
	showHero: (icon: CardIcon?) -> (),
	-- `dark`: one who isn't here yet, in the shadows.
	showEnemy: (defId: string, dark: boolean?) -> (),
	animate: (elapsed: number) -> (),
}

-- Their feet are at (x, feet). `height`: a usual hero's, as a share of the parent's width.
function GuildKit.figure(
	parent: Instance,
	x: number,
	feet: number,
	height: number,
	z: number,
	mirrored: boolean,
	phase: number
): Figure
	local holder = MoreKit.frame("Figure", at(x, feet), at(0, 0), parent, z)
	holder.AnchorPoint = Vector2.new(0.5, 1)
	holder.SizeConstraint = Enum.SizeConstraint.RelativeXX
	local glow = GuildTheme.picture("Glow", "", at(0.5, 0.5), at(1.06, 1.06), holder, z)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.ImageTransparency = 0.5
	local body = GuildTheme.picture("Body", "", at(0, 0), at(1, 1), holder, z + 1)
	local art: SpriteSheets.FighterSprite? = nil
	local shown = 0
	local function pose(elapsed: number)
		local sheet = art
		if sheet == nil or #sheet.idle == 0 then
			return
		end
		local frame = sheet.idle[math.floor((elapsed + phase) / FRAME_TIME) % #sheet.idle + 1]
		if frame == shown then
			return
		end
		shown = frame
		local index, cell = (frame - 1) % sheet.perImage, sheet.cellSize
		local offset = Vector2.new(index % sheet.columns * cell.X, index // sheet.columns * cell.Y)
		for _, picture in { body, glow } do
			picture.Image = sheet.images[(frame - 1) // sheet.perImage + 1]
			picture.ImageRectOffset = if mirrored then offset + Vector2.new(cell.X, 0) else offset
			picture.ImageRectSize = if mirrored then Vector2.new(-cell.X, cell.Y) else cell
		end
	end
	local function show(sheet: SpriteSheets.FighterSprite?, light: Color3, shade: Color3)
		art, shown = sheet, 0
		holder.Visible = sheet ~= nil
		if sheet then
			local grow = math.min(height / USUAL_HERO, height * TALLEST / sheet.bodySize.Y)
			holder.Size = at(sheet.cellSize.X * grow, sheet.cellSize.Y * grow)
			glow.ImageColor3, body.ImageColor3 = light, shade
			pose(0)
		end
	end
	show(nil, C.White, C.White)
	return {
		holder = holder,
		showHero = function(icon: CardIcon?)
			local definition = if icon then HeroDefinitions[icon.heroId] else nil
			local sheet = if icon and definition then HeroArt.of(icon.heroId, icon.ascended, icon.skin) else nil
			show(sheet, if definition then C.Rarity[definition.look] or C.White else C.White, C.White)
		end,
		showEnemy = function(defId: string, dark: boolean?)
			local definition = EnemyDefinitions[defId]
			local sheet = if definition then SpriteSheets.enemies[definition.look or defId] else nil
			if dark then
				show(sheet, IN_SHADOW, IN_SHADOW)
			else
				show(sheet, C.Crimson, if definition and definition.shade then definition.shade else C.White)
			end
		end,
		animate = pose,
	}
end

-- A big reward of the pass in its case: a picture standing on the case's floor, `height` of the case tall whatever its
-- width. What reaches past the case (wings) is cut off. Returns the way to show one, `grow` times that tall.
function GuildKit.prizeCase(
	parent: Instance,
	position: UDim2,
	size: UDim2,
	height: number,
	z: number
): (image: string, grow: number?) -> ()
	local case = MoreKit.frame("Case", position, size, parent, z)
	case.ClipsDescendants = true
	local picture = GuildTheme.picture("Prize", "", at(0.5, 1), at(4, height), case, z)
	picture.AnchorPoint = Vector2.new(0.5, 1)
	return function(image: string, grow: number?)
		picture.Image = image
		picture.Size = at(4, height * (grow or 1))
	end
end

-- Prizes -----------------------------------------------------------------------------------------------------------

export type PrizePart = { icon: string, amount: string, name: string }

-- What stands where the season's boss and pass are closed: before season 1, or after the last one.
function GuildKit.closed(now: number): string
	return if GuildRules.clock(now).over then "SEASON HAS ENDED" else "OPENS SOON"
end

-- The loot bag this season's rewards give.
function GuildKit.bag(): GuildConfig.Bag
	return GuildBag.of(GuildRules.clock(VipSeason.now()).season)
end

-- VALOR in digits, ELITE's part (GuildClaims.bonus) after it.
function GuildKit.valor(valor: number, bonus: number?): string
	local words = SuperheroTheme.withCommas(valor)
	return if bonus and bonus > 0 then `{words} +{SuperheroTheme.withCommas(bonus)}` else words
end

-- What a prize holds, in a fixed order. `valor` comes first, with ELITE's `bonus`.
function GuildKit.prizeParts(prize: Prize, valor: number?, bonus: number?): { PrizePart }
	local parts: { PrizePart } = {}
	local function add(count: number?, icon: string, name: string)
		if count and count > 0 then
			table.insert(parts, { icon = icon, amount = SuperheroTheme.withCommas(count), name = name })
		end
	end
	if prize.skin then
		local skin = SkinDefinitions[prize.skin]
		local sprite = if skin then SpriteSheets.heroes[skin.art] else nil
		table.insert(parts, {
			icon = if sprite then sprite.icon.image else UiIcons.Guild.SecretSkin,
			amount = "SKIN",
			name = if skin then string.upper(skin.name) else "SECRET SKIN",
		})
	end
	if prize.hero then
		local hero = HeroDefinitions[prize.hero]
		local sprite = SpriteSheets.heroes[prize.hero]
		table.insert(parts, {
			icon = if sprite then sprite.icon.image else UiIcons.Guild.SecretHero,
			amount = "HERO",
			name = if hero then string.upper(hero.name) else "SECRET CHARACTER",
		})
	end
	if valor and valor > 0 then
		table.insert(parts, { icon = UiIcons.Guild.Valor, amount = GuildKit.valor(valor, bonus), name = "VALOR" })
	end
	if prize.bags then
		local bag = GuildKit.bag()
		add(prize.bags, UiIcons.Guild.SmallBags[bag.id] or "", `{string.upper(bag.name)}S`)
	end
	add(prize.tokens, UiIcons.Guild.Token, "GUILD TOKENS")
	add(prize.mythicTokens, UiIcons.MythicToken, "MYTHIC TOKENS")
	add(prize.luckyRecruits, UiIcons.LuckyRecruit, "LUCKY RECRUITS")
	add(prize.eggs, UiIcons.Pets.EggIcon, "PET EGGS")
	add(prize.emblemTokens, UiIcons.Emblem, "EMBLEM TOKENS")
	add(prize.largeScrolls, UiIcons.Scrolls.large, "LARGE SCROLLS")
	add(prize.ore, UiIcons.Ore, "ORE")
	add(prize.gems, UiIcons.Gem, "GEMS")
	return parts
end

-- A prize as pictures with their amounts, left to right, every one the same height however long its number is.
-- `center`: in the middle, over more rows when one would make them small.
function GuildKit.prizeStrip(
	parent: Instance,
	parts: { PrizePart },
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
	layout.Wraps = center == true
	layout.Parent = strip
	local items: { Frame } = {}
	-- Each part's width, in its own heights.
	local widths: { number } = {}
	for index, part in parts do
		local words = #part.amount * DIGIT_WIDTH * AMOUNT_HEIGHT
		local width = 1 + words + PART_GAP
		local item = MoreKit.frame(`Part{index}`, UDim2.new(), at(1, 1), strip, z)
		item.LayoutOrder = index
		local shape = Instance.new("UIAspectRatioConstraint")
		shape.AspectRatio = width
		shape.Parent = item
		local icon = SuperheroTheme.icon("Icon", part.icon, at(0, 0.5), at(0.94 / width, 0.94), item)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.ZIndex = z + 1
		local top = (1 - AMOUNT_HEIGHT) / 2
		local left = GuildKit.LEFT
		GuildKit.text(
			item,
			"Amount",
			part.amount,
			LOOK.Words,
			1.05 / width,
			top,
			words / width,
			AMOUNT_HEIGHT,
			left,
			z + 1
		)
		items[index], widths[index] = item, width
	end
	-- How many rows the parts take in a strip `room` of their heights wide.
	local function rowsIn(room: number): number
		local rows, used = 1, 0
		for _, width in widths do
			if used > 0 and used + width > room then
				rows += 1
				used = 0
			end
			if width > room then
				return math.huge
			end
			used += width
		end
		return rows
	end
	local function fit()
		local shape = strip.AbsoluteSize
		if shape.Y <= 0 then
			return
		end
		local best = 0
		for rows = 1, if center then 3 else 1 do
			local height = 1 / rows
			for _ = 1, 30 do
				if rowsIn(shape.X / shape.Y / height * 0.98) <= rows then
					break
				end
				height *= 0.94
			end
			best = math.max(best, height)
		end
		for _, item in items do
			item.Size = at(1, best)
		end
	end
	strip:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return strip
end

-- A number with its picture before it, for a price or a purse. Returns the way to change it.
function GuildKit.amount(
	parent: Instance,
	icon: string,
	position: UDim2,
	size: UDim2,
	z: number,
	color: Color3
): (text: string) -> ()
	local root = MoreKit.frame("Amount", position, size, parent, z)
	GuildKit.icon(root, "Icon", icon, 0.16, 0.5, 0.95, z + 1)
	local label = GuildKit.text(root, "Text", "", color, 0.33, 0.12, 0.65, 0.76, GuildKit.LEFT, z + 1)
	return function(text: string)
		label.Text = text
	end
end

return GuildKit
