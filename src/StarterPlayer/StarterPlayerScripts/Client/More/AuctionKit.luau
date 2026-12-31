--!strict
local F = game:GetService("ReplicatedStorage").Features
local Tradeable = require(F.Auction.Tradeable)
local LootBags = require(F.Bag.LootBags)
local Gear = require(F.Gear.GearStats)
local Heroes = require(F.Heroes.HeroDefinitions)
local Pets = require(F.Pets.PetStats)
local ShopConfig = require(F.Shop.ShopConfig)
local SkinDefinitions = require(F.Skins.SkinDefinitions)
local Sheets = require(F.Sprites.SpriteSheets)
local Icons = require(F.UI.UiIcons)
local Kit = require(script.Parent.Parent.UI.MenuKit)
local Theme = require(script.Parent.Parent.UI.SuperheroTheme)
local More = require(script.Parent.MoreKit)
local Sound = require(script.Parent.Parent.Audio.SoundPlayer)
local C = Theme.COLORS
local at = UDim2.fromScale
local K = {}

function K.text(
	parent: GuiObject,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3?,
	left: boolean?
)
	local t = Theme.text(
		"Label",
		value,
		color or C.White,
		at(x, y),
		at(w, h),
		parent,
		{ align = if left then Enum.TextXAlignment.Left else nil, strokeThickness = 1.5, zIndex = parent.ZIndex + 3 }
	)

	return t
end
function K.button(
	parent: GuiObject,
	label: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: More.ButtonColor,
	fn: () -> ()
)
	local b = More.button(label, label, at(x, y), at(w, h), parent, color, parent.ZIndex + 4)
	b.root.Activated:Connect(function()
		Sound.play("ui_click")
		fn()
	end)
	return b
end
function K.dot(parent: GuiObject)
	local dot = Kit.frame("Unread", C.Crimson, at(0.91, 0.03), at(0.16, 0.36), parent)
	dot.ZIndex = parent.ZIndex + 6
	Theme.corner(dot, 20)
	Instance.new("UIAspectRatioConstraint").Parent = dot
	dot.Visible = false
	return dot
end
function K.field(
	parent: GuiObject,
	hint: string,
	value: string,
	x: number,
	y: number,
	w: number,
	h: number,
	numeric: boolean
)
	local frame = Kit.frame("Input", C.Ink, at(x, y), at(w, h), parent)
	frame.ZIndex = parent.ZIndex + 2
	Theme.stroke(frame, C.Steel, 1.5)
	local box = Instance.new("TextBox")
	box.Name = hint
	box.BackgroundTransparency = 1
	box.Font = Enum.Font.Arcade
	box.TextColor3 = C.White
	box.PlaceholderColor3 = C.SlateLight
	box.TextScaled = true
	box.ClearTextOnFocus = numeric
	box.Text = value
	box.PlaceholderText = hint
	box.Position = at(0.04, 0.18)
	box.Size = at(0.92, 0.64)
	box.ZIndex = frame.ZIndex + 1
	box.Parent = frame
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if numeric then
			box.Text = string.sub(string.gsub(box.Text, "%D", ""), 1, 10)
		elseif #box.Text > 128 then
			box.Text = ""
		end
	end)
	return box
end
function K.format(n: number): string
	local r = string.reverse(tostring(math.abs(n))):gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return if n < 0 then "-" .. r else r
end
function K.quantity(item): string
	return if Tradeable.singleLot(item) then "" else "  x" .. item.count
end
function K.describe(item)
	local title, rarity, kind = Tradeable.describe(item)
	local q, r = item.quality, item.rank
	local badge = if item.kind == "Gear"
		then `{Gear.grade(q)} +{r}`
		elseif item.kind == "Pets" then `{Pets.grade(q)} {r}★`
		elseif item.kind == "Heroes" or item.kind == "Skins" or item.kind == "Passes" then nil
		else "x" .. item.count
	return string.upper(title), Kit.RARITY_COLORS[rarity] or C.GoldLight, kind, badge
end
function K.details(item)
	local id, q, r = item.id, item.quality, item.rank
	local lines = {}
	if item.kind == "Gear" then
		table.insert(lines, table.concat(Gear.describe(id, q, r, item.rolls), " • "))
		local passive, effect = Gear.describePassive(id, q, nil)
		if passive then
			table.insert(lines, passive .. " • " .. (effect or ""))
		end
		local skill, power, cd = Gear.describeAbility(id, q)
		if skill then
			table.insert(lines, skill .. " • " .. (power or "") .. (if cd then " • " .. cd .. "s" else ""))
		end
	elseif item.kind == "Pets" then
		table.insert(lines, Pets.describePassive(id, q, r))
		table.insert(lines, Pets.describeSkill(id, q, r))
	elseif item.kind == "Heroes" then
		table.insert(lines, "UNOPENED HERO COPY • CAN BE LISTED AGAIN")
	elseif item.kind == "Skins" then
		local skin = SkinDefinitions[id]
		table.insert(
			lines,
			`+{math.round(skin.bonus * 100)}% HP AND ATTACK • ONLY {string.upper(Heroes[skin.hero].name)} CAN WEAR IT`
		)
		table.insert(lines, "UNUSED SKIN • CAN BE LISTED AGAIN")
	elseif item.kind == "Bags" then
		table.insert(lines, "UNOPENED WORLD BOSS LOOT BAG")
	elseif item.kind == "Passes" then
		table.insert(lines, "UNUSED GAMEPASS • CAN BE LISTED AGAIN")
		table.insert(lines, ShopConfig.PASSES[id].blurb)
	else
		table.insert(lines, "HATCH THIS EGG IN THE PETS MENU")
	end
	if q then
		table.insert(lines, 1, `QUALITY {math.round(q * 1000) / 10}%`)
	end
	return lines
end
function K.picture(parent: GuiObject, item, x: number, y: number, w: number, h: number, fn: () -> ())
	local root = Kit.blankButton("Item", C.Ink, at(x, y), at(w, h), parent)
	root.ZIndex = parent.ZIndex + 2
	local _, rarity = Tradeable.describe(item)
	local rim = Theme.cardBevel(root, Icons.Slices.Raid.Steel, root.ZIndex + 2, 0.28)
	Theme.rarityTrim(rim, rarity)
	local art = Kit.portrait("Icon", at(0.065, 0.055), at(0.87, 0.86), root, false)
	art.ZIndex = root.ZIndex + 1
	local id = item.id
	if item.kind == "Gear" then
		Kit.showGear(art, id)
	elseif item.kind == "Heroes" then
		Kit.showArt(art, id, true, true)
	elseif item.kind == "Skins" then
		Kit.showArt(art, SkinDefinitions[id].hero, true, true, id)
	elseif item.kind == "Pets" then
		art.Image = Sheets.pets[id].portrait.image
	elseif item.kind == "Bags" then
		art.Image = LootBags.byId[id].icon
	elseif item.kind == "Passes" then
		art.Image = Icons.ShopArt.Passes[id]
	else
		art.Image = Icons.Pets.EggIcon
	end
	local _, _, _, badge = K.describe(item)
	if badge then
		K.text(root, badge, 0.04, 0.69, 0.92, 0.26, C.GoldLight)
	end
	root.Activated:Connect(fn)
	return root
end
return K
