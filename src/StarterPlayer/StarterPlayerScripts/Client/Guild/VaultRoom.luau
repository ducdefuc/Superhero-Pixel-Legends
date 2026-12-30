--!strict
-- The guild's SHOP, in its vault: what guild tokens buy (GuildConfig.SHOP), the first two large and the others beside
-- them. A loot bag says what's in it before it's bought.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildClaims = require(ReplicatedStorage.Features.Guild.GuildClaims)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local GuildRules = require(ReplicatedStorage.Features.Guild.GuildRules)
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
-- How many stand large, and the others' columns.
local LARGE, COLUMNS = 2, 3

local VaultRoom = {}

function VaultRoom.create(parent: Frame, context: GuildKit.Context): GuildKit.Page
	local frame = GuildKit.room(parent, "Vault", "GUILD SHOP", function()
		context.go("Headquarters")
	end)
	local setTokens = GuildKit.purse(frame, UiIcons.Guild.Token)

	local cards = {}
	for index, item in GuildConfig.SHOP do
		local large = index <= LARGE
		local column, row = (index - 1 - LARGE) % COLUMNS, (index - 1 - LARGE) // COLUMNS
		-- What's in the bag takes a button's place.
		local lift = if item.random then 0.12 else 0
		local card = GuildTheme.card(
			item.id,
			if large then at(0.04 + (index - 1) * 0.215, 0.165) else at(0.474 + column * 0.164, 0.165 + row * 0.395),
			if large then at(0.207, 0.77) else at(0.156, 0.375),
			frame,
			6
		)
		-- Shares of the card: the large one has more room for its picture.
		local parts = GuildKit.prizeParts(item.prize)
		local picture = if parts[1] then parts[1].icon else ""
		if large then
			local glow = GuildTheme.picture("Glow", UiIcons.Guild.Spot, at(0.5, 0.34 - lift / 2), at(1, 0.5), card, 7)
			glow.AnchorPoint = Vector2.new(0.5, 0.5)
			glow.ImageColor3 = LOOK.Gold
			glow.ImageTransparency = 0.7
			local icon = SuperheroTheme.icon("Icon", picture, at(0.5, 0.33 - lift / 2), at(0.7, 0.7), card)
			icon.AnchorPoint = Vector2.new(0.5, 0.5)
			icon.SizeConstraint = Enum.SizeConstraint.RelativeXX
			icon.ZIndex = 8
			text(card, "Name", item.name, LOOK.Gold, 0.06, 0.585 - lift, 0.88, 0.07)
			text(card, "About", item.about, LOOK.Words, 0.06, 0.665 - lift, 0.88, 0.042)
			if item.random then
				local inside =
					MoreKit.button("Inside", "WHAT'S INSIDE", at(0.12, 0.605), at(0.76, 0.1), card, "Cobalt", 10)
				inside.root.Activated:Connect(function()
					SoundPlayer.play("ui_click")
					context.showBag(GuildKit.bag().id)
				end)
			end
		else
			GuildKit.icon(card, "Icon", picture, 0.5, 0.25, 0.36, 8)
			text(card, "Name", item.name, C.White, 0.05, 0.445, 0.9, 0.115)
			text(card, "About", item.about, LOOK.Soft, 0.06, 0.57, 0.88, 0.075)
		end
		local left =
			text(card, "Left", "", LOOK.Soft, 0.05, if large then 0.735 else 0.655, 0.9, if large then 0.04 else 0.075)
		local button = MoreKit.button(
			"Buy",
			"",
			if large then at(0.12, 0.81) else at(0.12, 0.75),
			if large then at(0.76, 0.13) else at(0.76, 0.2),
			card,
			"Green",
			10
		)
		-- The token's picture before the price.
		GuildKit.icon(button.root, "Token", UiIcons.Guild.Token, 0.2, 0.5, 0.74, 14)
		button.label.Position = at(0.34, button.label.Position.Y.Scale)
		button.label.Size = at(0.56, button.label.Size.Y.Scale)
		button.root.Activated:Connect(function()
			local view = context.view
			if view == nil then
				return
			end
			local part = view.guild
			if item.random and context.restricted() then
				SoundPlayer.play("ui_error")
				context.toast("NOT AVAILABLE IN YOUR REGION", false)
			elseif GuildClaims.left(part, item, GuildRules.clock(context.now())) <= 0 then
				SoundPlayer.play("ui_error")
				context.toast(if item.weekly then "MORE NEXT WEEK" else "SOLD OUT THIS SEASON", false)
			elseif part.tokens < item.cost then
				SoundPlayer.play("ui_error")
				context.toast("NOT ENOUGH GUILD TOKENS", false)
			else
				SoundPlayer.play("ui_click")
				context.send("Buy", item.id)
			end
		end)
		cards[item.id] = { card = card, item = item, left = left, button = button }
	end

	local function update()
		local view = context.view
		if view == nil then
			return
		end
		local part = view.guild
		local season = GuildRules.clock(context.now())
		setTokens(SuperheroTheme.withCommas(part.tokens))
		for _, made in cards do
			local item = made.item
			local count = GuildClaims.left(part, item, season)
			made.left.Text = if count > 0
				then `{count} LEFT THIS {if item.weekly then "WEEK" else "SEASON"}`
				else "SOLD OUT"
			made.button.setText(SuperheroTheme.withCommas(item.cost))
			local shut = item.random and context.restricted()
			local can = count > 0 and part.tokens >= item.cost and not shut
			made.button.setPalette(MoreKit.PALETTES[if can then "Green" else "Slate"])
		end
	end
	return { frame = frame, room = "Vault", update = update }
end

return VaultRoom
