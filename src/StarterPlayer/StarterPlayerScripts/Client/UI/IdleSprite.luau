--!strict
-- A hero standing in a menu's scene: the idle frames of their sheet with a glowing outline behind, bobbing.
-- The recruit banners and the shop's LIMITED banners use it. The caller ticks it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local MenuKit = require(script.Parent.MenuKit)

type FighterSprite = SpriteSheets.FighterSprite

local IDLE_FRAME_SECONDS = 0.42

export type AnimatedSprite = {
	holder: Frame,
	scale: UIScale,
	rim: ImageLabel,
	image: ImageLabel,
	heroId: string?,
	flipX: boolean,
	basePos: UDim2,
	bobAmp: number,
	bobSpeed: number,
	bobPhase: number,
	lastFrame: number,
}

local IdleSprite = {}

-- Computes sprite-sheet image & rect offset for 1-indexed frame `frame` (matching FighterView).
local function frameRect(art: FighterSprite, frame: number): (string, Vector2)
	local index = (frame - 1) % art.perImage
	local cell = art.cellSize
	return art.images[(frame - 1) // art.perImage + 1],
		Vector2.new((index % art.columns) * cell.X, (index // art.columns) * cell.Y)
end

-- `pose`: a frame of the sheet to hold instead of the idle ones.
local function applySpriteFrame(sprite: AnimatedSprite, idleIndex: number, pose: number?)
	local heroId = sprite.heroId
	if heroId == nil then
		sprite.image.Image = ""
		sprite.rim.Image = ""
		return
	end
	local art = SpriteSheets.heroes[heroId]
	if art == nil or #art.idle == 0 then
		if sprite.lastFrame ~= -1 then
			sprite.lastFrame = -1
			sprite.image.ImageRectOffset = Vector2.zero
			sprite.image.ImageRectSize = Vector2.zero
			sprite.rim.ImageRectOffset = Vector2.zero
			sprite.rim.ImageRectSize = Vector2.zero
			MenuKit.showArt(sprite.image, heroId, true, true)
			MenuKit.showArt(sprite.rim, heroId, true, true)
		end
		return
	end
	local frame = pose or art.idle[((idleIndex - 1) % #art.idle) + 1]
	if sprite.lastFrame == frame then
		return
	end
	sprite.lastFrame = frame
	local img, offset = frameRect(art, frame)
	local cell = art.cellSize
	local rectOff = if sprite.flipX then Vector2.new(offset.X + cell.X, offset.Y) else offset
	local rectSize = if sprite.flipX then Vector2.new(-cell.X, cell.Y) else cell

	sprite.image.Image = img
	sprite.image.ImageColor3 = Color3.new(1, 1, 1)
	sprite.image.ImageRectOffset = rectOff
	sprite.image.ImageRectSize = rectSize

	sprite.rim.Image = img
	sprite.rim.ImageRectOffset = rectOff
	sprite.rim.ImageRectSize = rectSize
end

-- Shows a hero (or a skin: a sheet of SpriteSheets.heroes).
function IdleSprite.setHero(sprite: AnimatedSprite, heroId: string?, rimColor: Color3?)
	if rimColor then
		sprite.rim.ImageColor3 = rimColor
	end
	if sprite.heroId == heroId then
		return
	end
	sprite.heroId = heroId
	sprite.lastFrame = 0
	applySpriteFrame(sprite, 1)
end

-- `size` holds a whole cell of the sheet, centered on `pos`; it bobs by `bobAmp` of its parent's height.
function IdleSprite.make(
	name: string,
	parent: Instance,
	pos: UDim2,
	size: UDim2,
	zIndex: number,
	flipX: boolean,
	bobAmp: number,
	bobSpeed: number,
	bobPhase: number,
	rimColor: Color3
): AnimatedSprite
	local holder = Instance.new("Frame")
	holder.Name = name
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = pos
	holder.Size = size
	holder.BackgroundTransparency = 1
	holder.ZIndex = zIndex
	holder.Parent = parent

	local scale = Instance.new("UIScale")
	scale.Parent = holder

	local rim = Instance.new("ImageLabel")
	rim.Name = "RimGlow"
	rim.AnchorPoint = Vector2.new(0.5, 0.5)
	rim.Position = UDim2.fromScale(0.5, 0.5)
	rim.Size = UDim2.fromScale(1.07, 1.07)
	rim.BackgroundTransparency = 1
	rim.ImageColor3 = rimColor
	rim.ImageTransparency = 0.44
	rim.ResampleMode = Enum.ResamplerMode.Pixelated
	rim.ScaleType = Enum.ScaleType.Fit
	rim.ZIndex = zIndex
	rim.Parent = holder

	local image = Instance.new("ImageLabel")
	image.Name = "Sprite"
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(1, 1)
	image.BackgroundTransparency = 1
	image.ResampleMode = Enum.ResamplerMode.Pixelated
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = zIndex + 1
	image.Parent = holder

	return {
		holder = holder,
		scale = scale,
		rim = rim,
		image = image,
		heroId = nil,
		flipX = flipX,
		basePos = pos,
		bobAmp = bobAmp,
		bobSpeed = bobSpeed,
		bobPhase = bobPhase,
		lastFrame = 0,
	}
end

-- `pose`: see applySpriteFrame.
function IdleSprite.tick(sprite: AnimatedSprite, elapsed: number, pose: number?)
	if sprite.heroId == nil then
		return
	end
	local idleIdx = math.floor((elapsed + sprite.bobPhase) / IDLE_FRAME_SECONDS) + 1
	applySpriteFrame(sprite, idleIdx, pose)
	local dy = math.sin(elapsed * sprite.bobSpeed + sprite.bobPhase) * sprite.bobAmp
	sprite.holder.Position =
		UDim2.new(sprite.basePos.X.Scale, sprite.basePos.X.Offset, sprite.basePos.Y.Scale + dy, sprite.basePos.Y.Offset)
end

return IdleSprite
