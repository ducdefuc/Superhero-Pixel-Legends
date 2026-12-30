--!strict
-- What ELITE of the guild pass gives: everything on its row up to the player's tier at once, the rest as they climb, and
-- more VALOR on their pass. The button at the bottom buys it (ShopService).

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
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
local at = UDim2.fromScale
local text = GuildKit.text
local TIERS = GuildClaims.TIERS

-- What Roblox really asks for it, read once.
local price = GuildConfig.ELITE_PRICE
local priceRead = GuildConfig.ELITE_PRODUCT == 0

local EliteWindow = {}

-- What the buttons that lead to it say.
function EliteWindow.label(): string
	return if GuildConfig.ELITE_PRODUCT == 0
		then "ELITE  •  COMING SOON"
		else `UNLOCK ELITE  •  R$ {SuperheroTheme.withCommas(price)}`
end

function EliteWindow.readPrice(onRead: () -> ())
	if priceRead then
		return
	end
	priceRead = true
	task.spawn(function()
		local ok, info = pcall(function(): any
			return MarketplaceService:GetProductInfoAsync(GuildConfig.ELITE_PRODUCT, Enum.InfoType.Product)
		end)
		if ok and typeof(info) == "table" and typeof(info.PriceInRobux) == "number" then
			price = info.PriceInRobux
			onRead()
		end
	end)
end

function EliteWindow.create(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildElite", "ELITE PASS", at(0.8, 0.84))
	local content = window.content

	-- Its last reward, on the left.
	local case = GuildTheme.card("Skin", at(0.01, 0.045), at(0.27, 0.74), content, 6)
	GuildTheme.trim(case, false, C.PurpleLight)
	local light = GuildTheme.picture("Light", UiIcons.Guild.Spot, at(0.5, 0.42), at(0.96, 0.8), case, 7)
	light.AnchorPoint = Vector2.new(0.5, 0.5)
	light.ImageColor3 = C.PurpleLight
	light.ImageTransparency = 0.66
	local showSkin = GuildKit.prizeCase(case, at(0.03, 0.03), at(0.94, 0.735), 0.8, 8)
	local skinName = text(case, "Name", "", C.White, 0.04, 0.785, 0.92, 0.085)
	text(case, "Tier", `SKIN  •  TIER {TIERS}`, C.PurpleLight, 0.04, 0.885, 0.92, 0.065)

	-- What it gives, on the right.
	local function box(name: string, title: string, color: Color3, y: number, h: number)
		local made = GuildTheme.card(name, at(0.295, y), at(0.695, h), content, 6, 0.28)
		GuildTheme.trim(made, false, color)
		text(made, "Title", title, color, 0.03, 0.09, 0.56, 0.2, GuildKit.LEFT)
		local tiers = text(made, "Tiers", "", LOOK.Words, 0.6, 0.1, 0.37, 0.18, GuildKit.RIGHT)
		local none = text(made, "None", "", LOOK.Soft, 0.04, 0.5, 0.92, 0.22)
		local strip: Frame? = nil
		return function(from: number, to: number, season: number, otherwise: string)
			if strip then
				strip:Destroy()
				strip = nil
			end
			local some = from <= to
			none.Text = if some then "" else otherwise
			tiers.Text = if not some then "" elseif from == to then `TIER {from}` else `TIERS {from}-{to}`
			if some then
				local parts = GuildKit.prizeParts(GuildClaims.rowSum("paid", from, to, season))
				strip = GuildKit.prizeStrip(made, parts, at(0.03, 0.36), at(0.94, 0.56), 9, true)
			end
		end
	end
	local showNow = box("Now", "YOURS RIGHT AWAY", LOOK.Gold, 0.045, 0.285)
	local showLater = box("Later", "AS YOU CLIMB", C.PurpleLight, 0.345, 0.285)
	local more = GuildTheme.card("Valor", at(0.295, 0.645), at(0.695, 0.14), content, 6, 0.28)
	GuildTheme.trim(more, false, C.CyanLight)
	GuildKit.icon(more, "Icon", UiIcons.Guild.Valor, 0.065, 0.5, 0.74, 9)
	text(
		more,
		"Text",
		`+{GuildConfig.ELITE_VALOR}% VALOR, SO YOUR TIERS COME FASTER`,
		C.White,
		0.125,
		0.3,
		0.85,
		0.4,
		GuildKit.LEFT
	)

	local buy = MoreKit.button("Buy", "", at(0.27, 0.83), at(0.46, 0.15), content, "Green", 9)
	buy.root.Activated:Connect(function()
		SoundPlayer.play("ui_click")
		context.buyElite()
	end)

	window.update = function()
		local view = context.view
		if view == nil then
			return
		end
		local part = view.guild
		local clock = GuildRules.clock(context.now())
		if part.elite or clock.over then
			window.hide()
			return
		end
		local season = clock.season
		local mine = context.live() and part.season == season
		local tier = if mine then (GuildClaims.tier(part.valor)) else 0
		showNow(1, tier, season, "EVERY TIER YOU REACHED BEFORE BUYING")
		showLater(tier + 1, TIERS, season, "YOU REACHED EVERY TIER!")

		local rewards = GuildRules.season(season)
		local skin = SkinDefinitions[rewards.skin]
		local art = if skin then SpriteSheets.heroes[skin.art] else nil
		skinName.Text = if skin then string.upper(skin.name) else "SECRET SKIN"
		showSkin(if art then art.card.image else UiIcons.Guild.SecretSkin, if art then rewards.skinGrow else nil)
		buy.setText(EliteWindow.label())
		buy.setPalette(MoreKit.PALETTES[if GuildConfig.ELITE_PRODUCT == 0 then "Slate" else "Green"])
	end
	return window
end

return EliteWindow
