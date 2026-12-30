--!strict
-- Morphique's passive: as a wave starts she turns into the hero whose face she wears, for a moment ("Face").
-- Ascended she fires along when that hero uses its ultimate ("CurtainCall").

local FX = require(script.Parent.FighterScene)
local SceneClock = require(script.Parent.SceneClock)
local SceneKeeper = require(script.Parent.SceneKeeper)
local TweenService = game:GetService("TweenService")

local BorrowedFace = {}

local AS_THEM = 0.75
-- UltimateCatalog's LANDS has it too.
local SHOT = 0.14

type Face = { holder: Frame, back: () -> () }

local faces: SceneKeeper.Keeper<Face> = SceneKeeper.new()

-- Herself again at once: her own ultimate starts.
function BorrowedFace.stop(layer: Frame, source: number?)
	for _, face in faces.take(layer, source) do
		face.holder:Destroy()
		face.back()
	end
end

local function wear(layer: Frame, context: FX.Later)
	BorrowedFace.stop(layer, context.source)
	local p = context.pieces
	local center = context.hero.center
	local look = if context.look then context.look() else nil
	local h = FX.holder(layer, "BorrowedFace", 1.3)
	FX.pop(h, "Change", p.burst or p.spark, center, 0, { from = 0.3, to = 0.85, time = 0.3, zIndex = 6 })
	FX.pop(h, "Shards", p.shards or p.bits, center, 0.05, { from = 0.5, to = 1.5, time = 0.4, zIndex = 6 })
	-- (With nobody else in the team it's her own face.)
	if look == nil or not context.alive or context.spots[1] == nil or context.spots[1].root == context.hero.root then
		return
	end
	local copy = FX.holder(layer, "BorrowedBody", AS_THEM + 0.5)
	local idle = FX.facing(look.idle[1], look.faces, 1)
	local flyer = FX.flyer(copy, idle, context.home())
	local flicker = SceneClock.tweenInfo(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(flyer.picture, flicker, { ImageColor3 = Color3.fromRGB(150, 185, 255) }):Play()
	FX.follow(copy, flyer, context.home, AS_THEM)
	context.setHidden(true, flyer)
	faces.keep(layer, context.source, {
		holder = copy,
		back = function()
			context.setHidden(false)
		end,
	})
	FX.after(copy, AS_THEM, function()
		BorrowedFace.stop(layer, context.source)
		FX.pop(h, "Back", p.burst or p.spark, context.hero.center, 0, {
			from = 0.3,
			to = 0.7,
			time = 0.26,
			zIndex = 6,
		})
	end)
end

local function bow(layer: Frame, context: FX.Later)
	local spot = context.spots[1]
	if spot == nil then
		return
	end
	local p = context.pieces
	local h = FX.holder(layer, "CurtainCall", 0.9)
	local from = FX.on(context.hero, Vector2.new(0.75, 0.62))
	FX.pop(h, "Gunner", p.gunner, FX.on(context.hero, Vector2.new(0.25, 0.55)), 0, {
		from = 0.7,
		to = 1,
		time = 0.45,
		zIndex = 5,
	})
	FX.throw(h, "Shot", p.bolt or p.triple, from, spot.center, SHOT - 0.02, 0.02, function()
		FX.pop(h, "Spark", p.spark, spot.center, 0, { from = 0.3, to = 1.1, time = 0.32, zIndex = 7 })
	end)
end

function BorrowedFace.update(layer: Frame, _ground: Frame, context: FX.Later)
	if context.stage == "Face" then
		wear(layer, context)
	else
		bow(layer, context)
	end
end

BorrowedFace.release = BorrowedFace.stop
BorrowedFace.clear = BorrowedFace.stop

return BorrowedFace
