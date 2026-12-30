--!strict
-- Fire Force's passive, Fire and Forget: a missile goes straight up out of his tubes ("MissileUp") and
-- comes down on an enemy seconds later ("MissileDown"), or together with his ultimate, twice as hard
-- ("MissileCalled").

local SpriteSheets = require(game:GetService("ReplicatedStorage").Features.Sprites.SpriteSheets)
local FX = require(script.Parent.FighterScene)
local View = require(script.Parent.FighterView)

local FireAndForget = {}

local FEET = Vector2.new(0.5, 1)
local TUBES = Vector2.new(-0.2, 0.94)
local CLIMB = 0.42
-- As the battle's own (PassiveRunner's MISSILE_FALL), and with the ultimate (UltimateCatalog.LANDS).
local FALL, CALLED = 0.35, 0.16

-- The pieces for a hero whose missiles come from its weapon (Quackmageddon): Dunphy's.
local function borrowed(): { [string]: FX.Piece }
	local art = SpriteSheets.enemies.DunphyBoss.ultimateEffects
	return {
		rocket = View.imageArt(art.rocket, 0.75) :: any,
		muzzle = View.imageArt(art.flash, 0.6) :: any,
		smoke = View.imageArt(art.smoke, 0.5) :: any,
		star = View.imageArt(art.impact, 0.6) :: any,
		boom = View.imageArt(art.impact, 1) :: any,
	}
end

function FireAndForget.update(layer: Frame, _ground: Frame, context: FX.Later)
	local p = context.pieces
	if p.nose == nil then
		p = borrowed()
	end
	local rocket = p.rocket or p.down
	if context.stage == "MissileUp" then
		local h = FX.holder(layer, "FireAndForget", 1)
		local tube = FX.on(context.hero, TUBES)
		FX.pop(h, "Launch", p.muzzle or p.flame, tube, 0, { from = 0.4, to = 1, time = 0.24, rotation = -90 })
		FX.pop(h, "Smoke", p.smoke or p.trail, tube, 0.05, { from = 0.2, to = 0.45, time = 0.6 })
		if rocket then
			local art = FX.image("Up", rocket, 5, h)
			art.Position = tube
			art.Rotation = -88
			FX.tween(
				art,
				CLIMB,
				{ Position = UDim2.fromScale(tube.X.Scale + 0.01, -0.15) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			FX.after(h, CLIMB, function()
				art:Destroy()
			end)
		end
		return
	end
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local called = context.stage == "MissileCalled"
	local fall = if called then CALLED else FALL
	local at = spot.center
	local h = FX.riding(layer, spot, "FireAndForget", 1.4)
	-- A small light under it, so you see where it's coming down.
	FX.pop(h, "Mark", p.glow or p.sparks, at, 0, { from = 1.4, to = 0.6, time = fall + 0.06, zIndex = 4 })
	FX.throw(h, "Down", rocket, UDim2.fromScale(at.X.Scale - 0.035, -0.12), at, fall, 0, function()
		FX.pop(h, "Boom", if called then p.boom else p.boom2 or p.boom, at, 0, {
			from = 0.25,
			to = if called then 0.95 else 0.7,
			time = 0.5,
			zIndex = 7,
		})
		FX.pop(h, "Star", p.star, at, 0, { from = 0.4, to = if called then 1.5 else 1.05, time = 0.26, zIndex = 8 })
		FX.pop(h, "Smoke", p.smoke, spot.feet, 0.2, { anchor = FEET, from = 0.4, to = 0.75, time = 0.6, zIndex = 5 })
	end)
end

return FireAndForget
