--!strict
-- SHOP > VIP > SEASON REWARDS (docs/VIP_SEASONS.md): what the player spent this season on top, and a tile for each of
-- the seven rewards with CLAIM on the ones they've reached. The button on top sells the VIP pass to who hasn't got
-- it, or picks the skin a reward gave. A tap on a tile says what its reward is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local Passes = require(ReplicatedStorage.Features.Shop.Passes)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SeasonLook = require(script.Parent.Parent.UI.SeasonLook)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SeasonKit = require(script.Parent.SeasonKit)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local REWARDS = Config.REWARDS
local LEFT = SeasonKit.LEFT
local at = UDim2.fromScale
local comma = SuperheroTheme.withCommas
local text, icon = SeasonKit.text, SeasonKit.icon

local HEADER_H, TILES_Y, GAP = 0.215, 0.24, 0.01
-- The header's bar, and how wide it is with the button beside it.
local BAR_X, BAR_W, BAR_W_SHORT = 0.29, 0.69, 0.46
-- Seconds each skin shows on the reward that lets you pick one.
local SKIN_SECONDS = 2

-- What a tile's reward is, for a tap on it.
local HINTS = {
	"GEMS FOR RECRUITS, EGGS AND UPGRADES",
	"STANDS UNDER YOUR NAME ON YOUR PLAYER CARD. YOURS FOREVER",
	"GOES AROUND YOUR PICTURE. YOURS FOREVER, NEVER SOLD AGAIN",
	"10 MYTHIC TOKENS TO CRAFT THE MYTHIC GEAR YOU WANT",
	"STANDS ON YOUR PICTURE. YOURS FOREVER, NEVER SOLD AGAIN",
	"ANY SKIN FROM THE SKINS TAB. IT COMES SEALED, SO YOU CAN TRADE IT",
	"THE SEASON'S BORDER AND CROWN, BIGGER AND MOVING. YOURS FOREVER",
}

export type Callbacks = {
	buyPass: () -> (),
	claim: (index: number) -> (),
	pickSkin: () -> (),
	hint: (text: string) -> (),
}

export type SeasonRewardsPage = {
	refresh: (view: PlayerView?, price: number) -> (),
	-- Once a second while the page shows.
	clock: () -> (),
}

type Tile = {
	root: TextButton,
	trim: ImageLabel,
	claim: SuperheroTheme.ArcadeButton,
	status: TextLabel,
	statusIcon: ImageLabel,
	-- Shows that season's look in the tile's picture.
	paint: (season: number) -> (),
}

local SeasonRewardsPage = {}

-- The reward's picture in `box`. Returns what shows a season's look in it.
local function buildPicture(box: Frame, reward: Config.Reward): (season: number) -> ()
	if reward.skin then
		icon(box, "Skin", "", 0.5, 0.5, 1, 1)
	elseif reward.gems then
		icon(box, "Gems", UiIcons.Gem, 0.5, 0.5, 0.8, 0.8)
	elseif reward.mythicTokens then
		icon(box, "Tokens", UiIcons.MythicToken, 0.5, 0.5, 0.8, 0.8)
	end
	local looks: { { label: ImageLabel, kind: number } } = {}
	local title: TextLabel? = nil
	for _, kind in reward.looks or {} do
		local slot = Config.LOOKS[kind].slot
		if slot == "title" then
			local plate = MoreKit.plate("Title", at(0, 0.24), at(1, 0.52), box, 8)
			local label = text(plate, "Text", "", COLORS.White, 0.07, 0.12, 0.86, 0.76)
			label.TextWrapped = true
			title = label
		else
			-- The border has the crown in it where a reward gives both.
			local size = if slot == "border" then 1.08 elseif #(reward.looks or {}) > 1 then 0.6 else 1
			table.insert(looks, { label = icon(box, slot, "", 0.5, 0.5, size, size), kind = kind })
		end
	end
	return function(season: number)
		for _, look in looks do
			SeasonLook.show(look.label, VipSeason.look(season, look.kind))
		end
		if title then
			local id = VipSeason.look(season, Config.TITLE)
			title.Text = VipSeason.titleText(id) or ""
			title.TextColor3 = VipSeason.colorOf(id)
		end
	end
end

function SeasonRewardsPage.create(page: Frame, callbacks: Callbacks): SeasonRewardsPage
	local view: PlayerView? = nil
	local shownSeason = 0

	local header = MoreKit.card("Header", at(0, 0), at(1, HEADER_H), page, 6)
	local title = text(header, "Title", "", COLORS.GoldLight, 0.022, 0.14, 0.25, 0.4, LEFT, 2.2)
	local ends = text(header, "Ends", "", COLORS.OffWhite, 0.022, 0.6, 0.25, 0.25, LEFT, 1.3)
	local spent = text(header, "Spent", "", COLORS.White, BAR_X, 0.1, BAR_W, 0.25, LEFT)
	local meter = SuperheroTheme.meter({
		name = "Points",
		position = at(BAR_X, 0.4),
		size = at(BAR_W, 0.22),
		parent = header,
		fillLight = COLORS.GoldLight,
		fillMain = COLORS.Amber,
		zIndex = 9,
	})
	local more = text(header, "More", "", COLORS.OffWhite, BAR_X, 0.665, BAR_W, 0.25, LEFT, 1.3)
	local top = MoreKit.button("Top", "", at(0.775, 0.22), at(0.205, 0.54), header, "Green", 9)

	local tiles: { Tile } = {}
	local skinPictures: { ImageLabel } = {}
	local width = (1 - GAP * (#REWARDS - 1)) / #REWARDS
	for index, reward in REWARDS do
		local root = Instance.new("TextButton")
		root.Name = `Reward{index}`
		root.Text = ""
		root.AutoButtonColor = false
		root.BackgroundColor3 = COLORS.White
		root.BorderSizePixel = 0
		root.Position = at((index - 1) * (width + GAP), TILES_Y)
		root.Size = at(width, 1 - TILES_Y)
		root.ZIndex = 7
		root.Parent = page
		SuperheroTheme.corner(root, 4)
		SuperheroTheme.gradient(root, COLORS.PlateTop, COLORS.PlateBottom, 90)
		SuperheroTheme.stroke(root, COLORS.Ink, 2)
		local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 8, 0.36)

		text(root, "Price", `R$ {comma(reward.robux)}`, COLORS.GoldLight, 0.06, 0.035, 0.88, 0.085)
		local box = MoreKit.frame("Picture", at(0.5, 0.32), at(0.74, 0.74), root, 8)
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.SizeConstraint = Enum.SizeConstraint.RelativeXX
		local paint = buildPicture(box, reward)
		if reward.skin then
			table.insert(skinPictures, box:FindFirstChild("Skin") :: ImageLabel)
		end
		local name = text(root, "Name", reward.name, COLORS.White, 0.06, 0.515, 0.88, 0.135)
		name.TextWrapped = true

		local chip = MoreKit.plate("InfinityGems", at(0.08, 0.675), at(0.84, 0.115), root, 8)
		icon(chip, "Icon", UiIcons.InfinityGem, 0.2, 0.5, 0.26, 0.76)
		text(chip, "Amount", comma(reward.infinityGems), SeasonKit.INFINITY, 0.36, 0.14, 0.58, 0.72, LEFT)

		local claim = MoreKit.button("Claim", "CLAIM", at(0.08, 0.82), at(0.84, 0.14), root, "Green", 9)
		local statusIcon = icon(root, "StatusIcon", "", 0.16, 0.89, 0.16, 0.08)
		local status = text(root, "Status", "", COLORS.Muted, 0.27, 0.85, 0.66, 0.08, LEFT, 1.3)
		root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			callbacks.hint(HINTS[index])
		end)
		claim.root.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			callbacks.claim(index)
		end)
		tiles[index] = {
			root = root,
			trim = trim,
			claim = claim,
			status = status,
			statusIcon = statusIcon,
			paint = paint,
		}
	end

	-- The skins a pick can be, in turn.
	local skins = VipSeason.skinChoices()
	local function showSkin(now: number)
		local skinId = skins[now // SKIN_SECONDS % #skins + 1]
		for _, picture in skinPictures do
			MenuKit.showArt(picture, SkinDefinitions[skinId].hero, true, false, skinId)
		end
	end

	local function clock()
		local now = VipSeason.now()
		local season = VipSeason.clock(now).season
		if season ~= shownSeason then
			shownSeason = season
			title.Text = `SEASON {season}`
			title.TextColor3 = VipSeason.theme(season).light
			for _, tile in tiles do
				tile.paint(season)
			end
		end
		ends.Text = SeasonKit.time(now)
		showSkin(now)
	end

	local function refresh(newView: PlayerView?, price: number)
		view = newView
		clock()
		local now = VipSeason.now()
		local open = VipSeason.clock(now).open
		local points = VipSeason.points(view, now)
		local pass = view ~= nil and view.passes.VIP ~= nil
		local picks = VipSeason.skinPicks(view)

		local following: Config.Reward? = nil
		for index, reward in REWARDS do
			local tile = tiles[index]
			local claimed = VipSeason.isClaimed(view, index, now)
			local reached = points >= reward.robux
			if not reached and following == nil then
				following = reward
			end
			local ready = reached and pass and not claimed
			tile.claim.root.Visible = ready
			tile.status.Visible = not ready
			tile.statusIcon.Visible = not ready
			tile.status.Text = if claimed then "CLAIMED" elseif reached then "NEEDS VIP" else "LOCKED"
			tile.status.TextColor3 = if claimed
				then COLORS.EmeraldLight
				elseif reached then COLORS.GoldLight
				else COLORS.Muted
			tile.statusIcon.Image = if claimed then UiIcons.Check else UiIcons.Lock
			SuperheroTheme.setTrim(tile.trim, ready, if claimed then COLORS.EmeraldLight else nil)
		end

		local goal = if following then following.robux else REWARDS[#REWARDS].robux
		spent.Text = if following
			then `SPENT THIS SEASON: R$ {comma(points)} / {comma(goal)}`
			else `SPENT THIS SEASON: R$ {comma(points)}`
		meter.setValue(points / goal)
		more.Text = if not open
			then "ROBUX YOU SPEND COUNT ONCE IT STARTS"
			elseif following then `R$ {comma(goal - points)} MORE TO THE NEXT REWARD`
			else "YOU REACHED EVERY REWARD. THANK YOU!"

		top.root.Visible = picks > 0 or not pass
		local sealed = Passes.sealed(view, "VIP") > 0
		top.setText(
			if picks > 0 then "PICK YOUR SKIN" elseif sealed then "USE VIP IN BAG" else `GET VIP  R$ {comma(price)}`
		)
		local bar = if top.root.Visible then BAR_W_SHORT else BAR_W
		meter.track.Size = at(bar, 0.22)
		spent.Size = at(bar, 0.25)
		more.Size = at(bar, 0.25)
	end

	top.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		if VipSeason.skinPicks(view) > 0 then
			callbacks.pickSkin()
		else
			callbacks.buyPass()
		end
	end)
	return { refresh = refresh, clock = clock }
end

return SeasonRewardsPage
