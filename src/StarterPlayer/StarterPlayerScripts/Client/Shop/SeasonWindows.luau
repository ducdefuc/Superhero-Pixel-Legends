--!strict
-- The VIP seasons' windows (docs/VIP_SEASONS.md): over the shop, HOW IT WORKS and PICK YOUR SKIN; and over the game,
-- once nothing else is in the way, what a season that ended gave the player.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Features.Shop.VipSeasonConfig)
local HeroStats = require(ReplicatedStorage.Features.Heroes.HeroStats)
local PlayerDataTypes = require(ReplicatedStorage.Features.PlayerData.PlayerDataTypes)
local SkinDefinitions = require(ReplicatedStorage.Features.Skins.SkinDefinitions)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local VipSeason = require(ReplicatedStorage.Features.Shop.VipSeason)
local ClearScreen = require(script.Parent.Parent.UI.ClearScreen)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SeasonLook = require(script.Parent.Parent.UI.SeasonLook)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local SeasonKit = require(script.Parent.SeasonKit)

type PlayerView = PlayerDataTypes.PlayerView

local COLORS = SuperheroTheme.COLORS
local at = UDim2.fromScale
local comma = SuperheroTheme.withCommas
local text, icon = SeasonKit.text, SeasonKit.icon

-- The skins' columns in the picker.
local COLUMNS = 4
-- Seconds the screen has to be clear before a season's results open (longer than CommunityInvite's, so only one of
-- the two opens), and their place over the menus.
local CLEAR_FOR, RESULTS_Z = 1.6, 80
local PLACES = { "1ST PLACE!", "2ND PLACE!", "3RD PLACE!" }

export type SkinPicker = {
	-- Opens it with the picks the player has left.
	show: (view: PlayerView?) -> (),
	hide: () -> (),
	-- Shows new data, and closes it once no pick is left.
	refresh: (view: PlayerView?) -> (),
}

-- What a season that ended gave: its rewards by themselves, or a place's prize.
export type Result = { season: number, infinityGems: number?, gems: number, place: number?, look: number? }

local SeasonWindows = {}

function SeasonWindows.howItWorks(parent: Instance): SeasonKit.Popup
	local popup = SeasonKit.popup(parent, "HowItWorks", at(0.86, 0.92))
	popup.setTitle("HOW IT WORKS")
	local first, last = Config.PRIZES[1], Config.PRIZES[#Config.PRIZES]
	local lines = {
		{ UiIcons.InfinityGem, "EVERY ROBUX YOU SPEND IN THE SEASON COUNTS" },
		{ UiIcons.ShopArt.Passes.VIP, "YOU NEED THE VIP PASS TO BE ON THE LIST" },
		{ UiIcons.Star, `PLACES 1 TO {last.from - 1} NEED R$ {comma(first.least)}, THE OTHERS R$ {comma(last.least)}` },
		{ UiIcons.Power, "WITH THE SAME AMOUNT, WHOEVER GOT THERE FIRST IS AHEAD" },
		{ UiIcons.Gem, "PRIZES COME AT THE SEASON'S END. CROWNS ARE FOREVER" },
		{ UiIcons.Lock, "NOBODY SEES WHAT YOU SPENT. HIDE MY VIP HIDES YOUR NAME" },
	}
	local top, step = 0.16, 0.134
	-- As wide as their words, so every line's letters are the same size.
	local longest = 0
	for _, line in lines do
		longest = math.max(longest, #line[2])
	end
	for index, line in lines do
		local row =
			MoreKit.plate(`Line{index}`, at(0.03, top + (index - 1) * step), at(0.94, step - 0.014), popup.plate, 23)
		icon(row, "Icon", line[1], 0.045, 0.5, 0.06, 0.76)
		text(row, "Text", line[2], COLORS.OffWhite, 0.095, 0.2, 0.885 * #line[2] / longest, 0.6, SeasonKit.LEFT, 1.3)
	end
	return popup
end

-- PICK YOUR SKIN: the skins the shop always sells. A tap picks one, and the button takes it.
function SeasonWindows.skinPicker(parent: Instance, onPick: (skinId: string) -> ()): SkinPicker
	local popup = SeasonKit.popup(parent, "SkinPicker", at(0.84, 0.92))
	popup.setTitle("PICK YOUR SKIN")
	local skins = VipSeason.skinChoices()
	local chosen: string? = nil
	local cards: { [string]: { root: TextButton, trim: ImageLabel, owned: ImageLabel } } = {}
	local rows = math.ceil(#skins / COLUMNS)
	local area = MoreKit.frame("Skins", at(0.025, 0.16), at(0.95, 0.665), popup.plate, 23)
	local gapX, gapY = 0.014, 0.03
	local width, height = (1 - gapX * (COLUMNS - 1)) / COLUMNS, (1 - gapY * (rows - 1)) / rows
	local note = text(popup.plate, "Note", "", COLORS.OffWhite, 0.03, 0.86, 0.6, 0.085, SeasonKit.LEFT, 1.3)
	note.ZIndex = 24
	local take = MoreKit.button("Take", "TAKE IT", at(0.66, 0.845), at(0.31, 0.12), popup.plate, "Green", 24)

	local function choose(skinId: string?)
		chosen = skinId
		for id, card in cards do
			SuperheroTheme.setTrim(card.trim, id == skinId)
		end
		local skin = if skinId then SkinDefinitions[skinId] else nil
		note.Text = if skin
			then `{string.upper(skin.name)}, FOR {string.upper(HeroStats.displayName(skin.hero))}`
			else "IT COMES SEALED: WEAR IT OR TRADE IT"
		take.setPalette(MoreKit.PALETTES[if skin then "Green" else "Slate"])
	end
	for index, skinId in skins do
		local skin = SkinDefinitions[skinId]
		local column, row = (index - 1) % COLUMNS, (index - 1) // COLUMNS
		-- The last row's in the middle if it isn't full.
		local inRow = if row == rows - 1 then #skins - row * COLUMNS else COLUMNS
		local shift = (COLUMNS - inRow) * (width + gapX) / 2
		local root = MenuKit.blankButton(
			skinId,
			COLORS.White,
			at(shift + column * (width + gapX), row * (height + gapY)),
			at(width, height),
			area
		)
		root.ZIndex = 23
		SuperheroTheme.corner(root, 4)
		SuperheroTheme.gradient(root, skin.color:Lerp(COLORS.Ink, 0.45), COLORS.PlateBottom, 90)
		SuperheroTheme.stroke(root, COLORS.Ink, 2)
		local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, 8, 0.36)
		local art = icon(root, "Art", "", 0.5, 0.42, 0.9, 0.72)
		MenuKit.showArt(art, skin.hero, true, false, skinId)
		text(root, "Name", string.upper(skin.name), COLORS.White, 0.05, 0.8, 0.9, 0.14)
		local owned = icon(root, "Owned", UiIcons.Check, 0.88, 0.14, 0.18, 0.18)
		cards[skinId] = { root = root, trim = trim, owned = owned }
		root.Activated:Connect(function()
			SoundPlayer.play("ui_tab")
			choose(skinId)
		end)
	end
	take.root.Activated:Connect(function()
		if chosen then
			SoundPlayer.play("ui_click")
			onPick(chosen)
		else
			SoundPlayer.play("ui_error")
		end
	end)

	local function refresh(view: PlayerView?)
		for skinId, card in cards do
			card.owned.Visible = view ~= nil and view.skins[skinId] == true
		end
		if VipSeason.skinPicks(view) < 1 then
			popup.hide()
		end
	end
	return {
		show = function(view: PlayerView?)
			if VipSeason.skinPicks(view) < 1 or popup.isOpen() then
				return
			end
			choose(nil)
			popup.show()
			refresh(view)
		end,
		hide = popup.hide,
		refresh = refresh,
	}
end

local function showResult(layer: Frame, result: Result)
	local modal = SuperheroTheme.modal({
		name = "SeasonResult",
		title = `SEASON {result.season} RESULTS`,
		parent = layer,
		size = at(0.6, 0.72),
	})
	modal.shade.ZIndex = RESULTS_Z
	local content = modal.content
	local place = result.place
	local color = if place and Config.PLACE_COLORS[place] then Config.PLACE_COLORS[place] else COLORS.GoldLight

	local stage = MoreKit.frame("Stage", at(0.5, 0.31), at(0.5, 0.5), content, 6)
	stage.AnchorPoint = Vector2.new(0.5, 0.5)
	local rays = icon(stage, "Rays", UiIcons.Pets.Sunburst, 0.5, 0.5, 1.7, 1.7)
	rays.SizeConstraint = Enum.SizeConstraint.RelativeYY
	rays.ImageColor3 = color
	rays.ImageTransparency = 0.55
	rays.ZIndex = 6
	local picture = icon(stage, "Picture", UiIcons.InfinityGem, 0.5, 0.5, 1, 0.8)
	if result.look then
		SeasonLook.show(picture, result.look)
		picture.Size = at(1, 1.12)
	elseif place then
		picture.Image = UiIcons.Gem
	end

	local title = if place then PLACES[place] or `{place}TH PLACE!` else "YOUR SEASON REWARDS"
	text(content, "Title", title, color, 0.05, 0.605, 0.9, 0.105, nil, 2.2)
	local words: { string } = {}
	if (result.infinityGems or 0) > 0 then
		table.insert(words, `+{comma(result.infinityGems or 0)} INFINITY GEMS`)
	end
	if result.gems > 0 then
		table.insert(words, `+{comma(result.gems)} GEMS`)
	end
	text(content, "Gems", table.concat(words, "   "), COLORS.CyanLight, 0.05, 0.715, 0.9, 0.075)
	local more = if result.look
		then "THE CROWN IS ON. CHANGE IT ON YOUR PLAYER CARD"
		elseif place then "THANK YOU FOR SUPPORTING THE GAME!"
		else "WHAT YOU HADN'T CLAIMED YET CAME BY ITSELF"
	text(content, "More", more, COLORS.Muted, 0.05, 0.795, 0.9, 0.05, nil, 1.2)
	local done = MoreKit.button("Done", "GREAT!", at(0.3, 0.865), at(0.4, 0.13), content, "Green", 9)

	local turn = TweenService:Create(
		rays,
		TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	)
	turn:Play()
	local open = true
	local function close()
		if open then
			open = false
			turn:Cancel()
			modal.shade:Destroy()
			SoundPlayer.play("ui_modal_close")
		end
	end
	done.root.Activated:Connect(close)
	modal.closeButton.root.Activated:Connect(close)
	modal.shade.Visible = true
	modal.panelScale.Scale = 0.88
	TweenService:Create(modal.panelScale, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	SoundPlayer.play("ui_modal_open")
	SoundPlayer.play("prog_gems_clink")
	SoundPlayer.play("battle_drop_special")
	while open do
		task.wait(0.2)
	end
end

-- Returns what queues a result: each opens in the first of `layers` once those are clear, one after the other.
function SeasonWindows.results(layers: { Frame }): (result: Result) -> ()
	local queue: { Result } = {}
	local running = false
	return function(result: Result)
		table.insert(queue, result)
		if running then
			return
		end
		running = true
		task.spawn(function()
			while #queue > 0 do
				ClearScreen.wait(layers, CLEAR_FOR)
				showResult(layers[1], table.remove(queue, 1) :: Result)
			end
			running = false
		end)
	end
end

return SeasonWindows
