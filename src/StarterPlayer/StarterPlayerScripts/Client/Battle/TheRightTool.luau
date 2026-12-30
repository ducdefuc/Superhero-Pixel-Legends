--!strict
-- Wonder Skroll's passive, The Right Tool: he shows which of the powers he has in hand ("Tool": 1 the rock fist, 2
-- the fire, 3 the force field), and with the fire each attack burns the others too ("ToolFire"). The force field
-- stays round him for as long as he uses it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local BattleLayout = require(script.Parent.BattleLayout)
local FX = require(script.Parent.FighterScene)
local SceneKeeper = require(script.Parent.SceneKeeper)

local TheRightTool = {}

local FIELD = "ToolField"
local ROCK, FIRE = 1, 2

local fields: SceneKeeper.Keeper<FX.Spot> = SceneKeeper.new()

-- (Only his ascended sheet has the force field on it.)
local function dome(p: { [string]: FX.Piece }): FX.Piece?
	if p.dome then
		return p.dome
	end
	local art = SpriteSheets.heroes.WonderSkrollLieutenantHero.ultimateEffects.dome
	local tall = SpriteSheets.canvasPixels
	return {
		image = art.image,
		size = UDim2.fromScale(art.size.X / tall / BattleLayout.ASPECT, art.size.Y / tall),
	}
end

function TheRightTool.update(layer: Frame, _ground: Frame, context: FX.Later)
	local p = context.pieces
	local hero = context.hero
	if context.stage == "ToolFire" then
		local spot = context.spots[1]
		if spot then
			local h = FX.holder(layer, "ToolFire", 0.6)
			-- (It comes with every attack, so it stays small: the sheet's meteor is as big as he is.)
			local spark = p.meteor and table.clone(p.meteor)
			if spark then
				spark.size = UDim2.fromScale(spark.size.X.Scale * 0.42, spark.size.Y.Scale * 0.42)
			end
			FX.pop(h, "Fire", p.star, spot.center, 0.05, { from = 0.3, to = 0.6, time = 0.28, zIndex = 5 })
			for _, other in context.line() do
				if other.root ~= spot.root then
					FX.throw(h, "Spark", spark, spot.center, other.center, 0.12, 0.05, function() end)
				end
			end
		end
		return
	end
	TheRightTool.release(layer, context.source)
	local h = FX.riding(layer, hero, "Tool", 0.9)
	local tool = context.count or ROCK
	local over = FX.on(hero, Vector2.new(0.35, 0.75))
	if tool == ROCK then
		FX.pop(h, "Rock", p.fist, over, 0, { from = 0.2, to = 0.85, time = 0.5, zIndex = 6, rotation = -20 })
		FX.pop(h, "Bits", p.rocks or p.four, over, 0.06, { from = 0.3, to = 0.6, time = 0.4, zIndex = 5 })
	elseif tool == FIRE then
		FX.pop(h, "Fire", p.blaze, over, 0, { from = 0.2, to = 0.5, time = 0.5, zIndex = 6, rotation = -35 })
		FX.pop(h, "Star", p.star, over, 0.06, { from = 0.3, to = 0.6, time = 0.35, zIndex = 5 })
	else
		local shell = dome(p)
		if shell then
			local scale = hero.height * 1.3 / shell.size.Y.Scale
			local art = FX.pin(hero, FIELD, shell, scale, Vector2.new(0, -0.06), 5)
			if art then
				art.AnchorPoint = Vector2.new(0.5, 1)
				art.ImageTransparency = 0.45
				FX.grow(art, 0.2, 1, 0.2, Enum.EasingStyle.Back)
				FX.sway(art, 0.8, { ImageTransparency = 0.65 })
				fields.keep(layer, context.source, hero)
			end
		end
	end
end

function TheRightTool.release(layer: Frame, source: number?)
	for _, spot in fields.take(layer, source) do
		FX.unpin(spot, FIELD, 0.2)
	end
end

TheRightTool.clear = TheRightTool.release

return TheRightTool
