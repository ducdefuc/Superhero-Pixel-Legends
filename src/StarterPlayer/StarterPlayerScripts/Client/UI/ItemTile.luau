--!strict
-- A small framed tile for one thing a hero wears: a piece of gear with its grade and power-up level,
-- or an emblem, in the trim of its rarity. An open slot is a dim tile with a dash. The player card
-- (PlayerCard), its inspector (PlayerInspect) and the leaderboards' HERO board (LeaderboardPage) all
-- show a hero's build with it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EmblemDefinitions = require(ReplicatedStorage.Features.Emblems.EmblemDefinitions)
local GearDefinitions = require(ReplicatedStorage.Features.Gear.GearDefinitions)
local GearStats = require(ReplicatedStorage.Features.Gear.GearStats)
local UiIcons = require(ReplicatedStorage.Features.UI.UiIcons)
local MenuKit = require(script.Parent.MenuKit)
local SuperheroTheme = require(script.Parent.SuperheroTheme)

local COLORS = SuperheroTheme.COLORS

-- What a piece of gear's tile shows of it (a GearTypes.GearSave has all of it).
export type Piece = { gearId: string, quality: number, level: number }

export type ItemTile = {
	root: Frame,
	-- Nil for an open slot.
	showGear: (piece: Piece?) -> (),
	showEmblem: (emblemId: string?) -> (),
}

local ItemTile = {}

function ItemTile.create(name: string, position: UDim2, size: UDim2, parent: Instance, zIndex: number): ItemTile
	local root = MenuKit.frame(name, COLORS.Inset, position, size, parent)
	root.ZIndex = zIndex
	SuperheroTheme.stroke(root, COLORS.Ink, 2)
	local trim = SuperheroTheme.cardBevel(root, UiIcons.Slices.Raid.Steel, zIndex + 1, 0.21)
	local icon = MenuKit.portrait("Icon", UDim2.fromScale(0.08, 0.08), UDim2.fromScale(0.84, 0.84), root, false)
	icon.ZIndex = zIndex + 1
	local function text(label: string, position_: UDim2, size_: UDim2, align: Enum.TextXAlignment?): TextLabel
		return SuperheroTheme.text(label, "", COLORS.White, position_, size_, root, {
			align = align,
			strokeThickness = 1.5,
			zIndex = zIndex + 2,
		})
	end
	local level = text("Level", UDim2.fromScale(0.22, 0.58), UDim2.fromScale(0.74, 0.38), Enum.TextXAlignment.Right)
	level.TextColor3 = COLORS.GoldLight
	local grade = text("Grade", UDim2.fromScale(0.055, 0.025), UDim2.fromScale(0.42, 0.4), Enum.TextXAlignment.Left)
	local empty = text("Empty", UDim2.fromScale(0.2, 0.28), UDim2.fromScale(0.6, 0.44))
	empty.Text = "-"
	empty.TextColor3 = COLORS.Slate

	-- The frame, for something of `rarity`, or for nothing.
	local function frame(rarity: string?)
		icon.Visible = rarity ~= nil
		empty.Visible = rarity == nil
		trim.ImageTransparency = if rarity then 0 else 0.56
		if rarity then
			SuperheroTheme.rarityTrim(trim, rarity)
		else
			SuperheroTheme.setTrim(trim, false)
		end
	end

	return {
		root = root,
		showGear = function(piece: Piece?)
			frame(if piece then GearDefinitions[piece.gearId].rarity else nil)
			level.Text = if piece and piece.level > 0 then `+{piece.level}` else ""
			grade.Text = if piece then GearStats.grade(piece.quality) else ""
			if piece then
				MenuKit.showGear(icon, piece.gearId)
				grade.TextColor3 = MenuKit.GRADE_COLORS[grade.Text] or COLORS.White
			end
		end,
		showEmblem = function(emblemId: string?)
			frame(if emblemId then EmblemDefinitions[emblemId].rarity else nil)
			level.Text = ""
			grade.Text = ""
			MenuKit.showEmblem(icon, emblemId)
		end,
	}
end

return ItemTile
