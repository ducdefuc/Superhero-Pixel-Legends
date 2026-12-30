--!strict
-- KNOW YOUR ENEMY: what this week's guild boss does (BossFights has the texts), how to beat it, and who comes when.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GuildBoss = require(ReplicatedStorage.Features.Guild.GuildBoss)
local GuildConfig = require(ReplicatedStorage.Features.Guild.GuildConfig)
local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local WorldBossConfig = require(ReplicatedStorage.Features.WorldBoss.WorldBossConfig)
local MoreKit = require(script.Parent.Parent.More.MoreKit)
local SuperheroTheme = require(script.Parent.Parent.UI.SuperheroTheme)
local GuildKit = require(script.Parent.GuildKit)
local GuildText = require(script.Parent.GuildText)
local GuildTheme = require(script.Parent.GuildTheme)

local C = SuperheroTheme.COLORS
local LOOK = GuildTheme.COLORS
local at = UDim2.fromScale
local text = GuildKit.text
local LEFT = GuildKit.LEFT
-- The abilities share this much of the window's height by the length of their texts, so they're all about as big.
local TOP, HEIGHT, GAP = 0.105, 0.52, 0.012
local LEAST = 150
-- How tall an ability's name is with its kind.
local SIDE = 0.086

local BossWindow = {}

function BossWindow.create(layer: Frame, context: GuildKit.Context): GuildKit.Window
	local window = GuildKit.window(layer, "GuildBossInfo", "KNOW YOUR ENEMY", at(0.88, 0.88))
	local content = window.content
	local story = text(content, "Story", "", LOOK.Soft, 0.02, 0.02, 0.96, 0.062)

	local rows = {}
	for index, kind in { "ALWAYS", "ULTIMATE", `AFTER {WorldBossConfig.TWIST_AT} S` } do
		local row = GuildTheme.pit(`Ability{index}`, at(0.01, 0), at(0.98, 0.1), content, 7)
		local side = MoreKit.frame("Side", at(0.012, 0.5), at(0.24, 1), row, 8)
		side.AnchorPoint = Vector2.new(0, 0.5)
		text(side, "Kind", kind, if index == 3 then C.CrimsonLight else C.CyanLight, 0, 0.06, 1, 0.34, LEFT)
		local name = text(side, "Name", "", LOOK.Gold, 0, 0.46, 1, 0.48, LEFT)
		local about = text(row, "About", "", C.White, 0.265, 0.07, 0.722, 0.86, LEFT)
		rows[index] = { frame = row, side = side, name = name, about = about }
	end

	local hint = GuildTheme.plate("Tip", at(0.01, 0.645), at(0.98, 0.105), content, 7)
	SuperheroTheme.stroke(hint, C.EmeraldLight, 2)
	text(hint, "Word", "TIP", C.EmeraldLight, 0.012, 0.2, 0.08, 0.6, LEFT)
	local tip = text(hint, "Text", "", C.White, 0.1, 0.1, 0.888, 0.8, LEFT)

	-- Who comes when: this week's first.
	local weeks = {}
	local count = #GuildBoss.BOSSES
	for index = 1, count do
		local width = 0.98 / count
		local card =
			GuildTheme.plate(`Week{index}`, at(0.01 + (index - 1) * width, 0.775), at(width - 0.01, 0.215), content, 7)
		SuperheroTheme.stroke(card, if index == 1 then LOOK.Gold else C.Ink, 2)
		local face = GuildTheme.picture("Face", "", at(0.03, 0.08), at(0.34, 0.84), card, 8)
		local name = text(card, "Name", "", C.White, 0.39, 0.16, 0.58, 0.34, LEFT)
		local when = text(card, "When", "", if index == 1 then LOOK.Gold else LOOK.Soft, 0.39, 0.55, 0.58, 0.28, LEFT)
		weeks[index] = { card = card, face = face, name = name, when = when }
	end

	window.update = function()
		local now = context.now()
		local live = context.live()
		local boss = GuildBoss.coming(now, live, 0)
		story.Text = boss.story
		tip.Text = boss.tip
		local abilities = {
			{ name = boss.traitName, about = boss.trait },
			{ name = boss.specialName, about = boss.special },
			{ name = boss.twistName, about = boss.twist },
		}
		local whole = 0
		for _, ability in abilities do
			whole += math.max(#ability.about, LEAST)
		end
		local y = TOP
		for index, ability in abilities do
			local row = rows[index]
			local height = (HEIGHT - 2 * GAP) * math.max(#ability.about, LEAST) / whole
			row.frame.Position, row.frame.Size = at(0.01, y), at(0.98, height)
			row.side.Size = at(0.24, SIDE / height)
			row.name.Text = string.upper(ability.name)
			row.about.Text = ability.about
			y += height + GAP
		end
		for index, card in weeks do
			local coming, starts, comes = GuildBoss.coming(now, live, index - 1)
			card.card.Visible = comes
			local art = SpriteSheets.enemies[coming.id]
			card.face.Image = if art then art.icon.image else ""
			card.name.Text = string.upper(coming.name)
			card.when.Text = if starts then GuildText.dates(starts, starts + GuildConfig.WEEK) else `WEEK {index}`
		end
	end
	return window
end

return BossWindow
