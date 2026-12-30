--!strict
-- MORE INFO on the secret boss: what he does in his three parts and his eight pieces with their chances. A tap on a
-- piece shows what it does in the place of his abilities.
local Features = game:GetService("ReplicatedStorage").Features

local GearDefinitions = require(Features.Gear.GearDefinitions)
local GearStats = require(Features.Gear.GearStats)
local Passes = require(Features.Shop.Passes)
local SecretBoss = require(Features.SecretBoss.SecretBoss)
local StatusEffects = require(Features.Battle.StatusEffects)
local RaidChrome = require(script.Parent.Parent.Raids.RaidChrome)
local SoundPlayer = require(script.Parent.Parent.Audio.SoundPlayer)
local MenuKit = require(script.Parent.Parent.UI.MenuKit)
local StatusTip = require(script.Parent.Parent.UI.StatusTip)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)

local C, scale = Theme.COLORS, UDim2.fromScale
local LEFT, RIGHT = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right

export type Info = {
	root: Frame,
	-- Back from a piece to his abilities; false if they're showing already.
	back: () -> boolean,
}

type Section = { title: string, tag: string, body: string, color: Color3 }

-- How thick a row's outline is: enough for Secret's and Divine's moving colors to show.
local ROW_EDGE = 2

local SecretBossInfo = {}

local function kit(): { Section }
	local boss = SecretBoss.BOSS
	local list = {
		{ title = "HOW TO BEAT HIM", tag = "", body = boss.tip, color = C.Emerald },
		{ title = boss.traitName, tag = "FROM THE START", body = boss.trait, color = C.Gold },
		{ title = boss.specialName, tag = "ULTIMATE", body = boss.special, color = C.Cyan },
		{ title = boss.twistName, tag = "FROM 60% HP", body = boss.twist, color = C.Crimson },
	}
	local last = boss.last
	if last then
		table.insert(list, { title = last.name, tag = "FROM 25% HP", body = last.text, color = C.Purple })
	end
	return list
end

local function piece(gearId: string): { Section }
	local gear = GearDefinitions[gearId]
	local list = {
		{
			title = gear.name,
			tag = string.upper(gear.slot),
			body = `At grade S: {table.concat(GearStats.preview(gearId), ", ")}`,
			color = C.Rarity[gear.rarity] or C.Gold,
		},
	}
	local passive, passiveText = GearStats.describePassive(gearId, 1)
	if passive then
		table.insert(list, { title = passive, tag = "PASSIVE", body = passiveText or "", color = C.Gold })
	end
	local ability, abilityText, cooldown = GearStats.describeAbility(gearId, 1)
	if ability then
		table.insert(
			list,
			{ title = ability, tag = `ABILITY, EVERY {cooldown} S`, body = abilityText or "", color = C.Cyan }
		)
	end
	return list
end

-- `owner` is the player's data, for the chances 2x Gear & Boss Drops doubles.
function SecretBossInfo.create(parent: Frame, owner: any): Info
	local root = MenuKit.frame("Info", C.Ink, scale(0, 0), scale(1, 0.8), parent)
	root.BackgroundTransparency = 1
	root.ZIndex = 21

	local box =
		RaidChrome.plate(root, "Texts", 0.005, 0.02, 0.6, 0.98, 21, { sliceScale = 0.66, insetX = 8, insetY = 7 })
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "Scroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = scale(1, 1)
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = C.Gold
	scroll.ZIndex = 22
	scroll.Parent = box
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = scroll

	local labels: { { label: TextLabel, more: number } } = {}
	local function sync()
		local height = parent.AbsoluteSize.Y
		if height > 0 then
			local px = math.clamp(math.floor(height * 0.036), 11, 20)
			for _, entry in labels do
				entry.label.TextSize = px + entry.more
			end
		end
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)

	local function line(
		name: string,
		text: string,
		color: Color3,
		order: number,
		more: number,
		holder: Instance
	): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Arcade
		label.Text = text
		label.TextColor3 = color
		label.TextWrapped = true
		label.TextXAlignment = LEFT
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.Size = scale(1, 0)
		label.LayoutOrder = order
		label.ZIndex = 25
		label.Parent = holder
		Theme.stroke(label, C.Ink, 1.3, Enum.ApplyStrokeMode.Contextual)
		Theme.growToText(label)
		table.insert(labels, { label = label, more = more })
		return label
	end

	local function fill(sections: { Section })
		for _, child in scroll:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		table.clear(labels)
		for index, section in sections do
			local _, content = RaidChrome.autoTray(scroll, `Section{index}`, index, 23, section.color)
			local inner = Instance.new("UIListLayout")
			inner.SortOrder = Enum.SortOrder.LayoutOrder
			inner.Padding = UDim.new(0, 3)
			inner.Parent = content
			local light = section.color:Lerp(C.White, 0.3)
			line("Title", string.upper(section.title), light, 1, 3, content)
			if section.tag ~= "" then
				line("Tag", section.tag, C.Muted, 2, -1, content)
			end
			local body = line("Body", StatusEffects.richText(section.body), C.OffWhite, 3, 0, content)
			body.RichText = true
			StatusTip.attach(body)
		end
		sync()
		scroll.CanvasPosition = Vector2.zero
	end

	-- His gear, rarest first.
	Theme.text("GearTitle", "HIS GEAR", C.GoldLight, scale(0.625, 0.02), scale(0.37, 0.075), root, {
		strokeThickness = 1.8,
		zIndex = 23,
	})
	local rows: { [string]: UIStroke } = {}
	local chosen: string? = nil
	local function choose(gearId: string?)
		chosen = gearId
		for id, stroke in rows do
			local picked = id == gearId
			stroke.Thickness = if picked then 3 else ROW_EDGE
			Theme.rarityStroke(
				stroke,
				if picked then nil else GearDefinitions[id].rarity,
				if picked then C.White else nil
			)
		end
		fill(if gearId then piece(gearId) else kit())
	end
	local items = SecretBoss.BOSS.items
	local top, height = 0.105, 0.895 / #items
	for index, item in items do
		local rarity = C.Rarity[item.rarity] or C.Steel
		local row = MenuKit.blankButton(
			item.id,
			C.White,
			scale(0.625, top + (index - 1) * height),
			scale(0.37, height * 0.9),
			root
		)
		row.ZIndex = 22
		Theme.gradient(row, C.Inset:Lerp(rarity, 0.3), C.Track, 0)
		rows[item.id] = Theme.stroke(row, rarity, ROW_EDGE)
		Theme.rarityStroke(rows[item.id], item.rarity)
		local icon = Theme.icon("Gear", "", scale(0.015, 0.04), scale(0.18, 0.92), row, false)
		icon.ZIndex = 24
		MenuKit.showGear(icon, item.id)
		Theme.text(
			"Name",
			string.upper(GearDefinitions[item.id].name),
			C.OffWhite,
			scale(0.21, 0.1),
			scale(0.77, 0.44),
			row,
			{ align = LEFT, strokeThickness = 1.4, zIndex = 24 }
		)
		Theme.text(
			"Rarity",
			string.upper(item.rarity),
			rarity:Lerp(C.White, 0.25),
			scale(0.21, 0.58),
			scale(0.4, 0.32),
			row,
			{ align = LEFT, strokeThickness = 1.2, zIndex = 24 }
		)
		local chance = Passes.dropChance(owner, SecretBoss.ODDS[item.rarity], SecretBoss.rarer(item.rarity))
		Theme.text(
			"Chance",
			MenuKit.percent(chance),
			C.GoldLight,
			scale(0.62, 0.55),
			scale(0.355, 0.37),
			row,
			{ align = RIGHT, strokeThickness = 1.3, zIndex = 24 }
		)
		row.Activated:Connect(function()
			SoundPlayer.play("ui_click")
			choose(if chosen == item.id then nil else item.id)
		end)
	end
	choose(nil)

	return {
		root = root,
		back = function(): boolean
			if chosen == nil then
				return false
			end
			choose(nil)
			return true
		end,
	}
end

return SecretBossInfo
