--!strict
-- Mirrors left-to-right battle ultimate scenes horizontally so opponent-side
-- PvP fighters (standing on the right, facing left) can play any FighterScene
-- or tank leap/ground/charge scene without modifying the ~150 scene modules.
--
-- How it works:
--   The scene runs in reflected coordinates (x' = 1 - x) inside `virtual`, a
--   hidden 1x1 Frame with the exact same AbsoluteSize as the 16:9 canvas.
--   Every RenderStepped (only while `virtual` has children), each descendant is
--   mirrored into `display` with:
--     AnchorPoint' = (1 - a.X, a.Y)
--     Position'    = (1 - p.X.Scale, -p.X.Offset, p.Y.Scale, p.Y.Offset)
--     Rotation'    = -Rotation
--   and every ImageLabel flips its ImageRect horizontally (using SpriteSheets
--   pixel dimensions for full-texture pieces).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpriteSheets = require(ReplicatedStorage.Features.Sprites.SpriteSheets)
local FighterScene = require(script.Parent.FighterScene)

export type Mirror = {
	virtual: Frame,
	display: Frame,
	sync: () -> (),
	displayOf: (Instance) -> Instance?,
	clear: () -> (),
	destroy: () -> (),
}

local MirrorLayer = {}

-- Prebuilt image -> pixel size lookup so full-texture pieces (ImageRectSize == 0)
-- can be horizontally flipped via ImageRectOffset = (w, 0), ImageRectSize = (-w, h).
local IMAGE_SIZES: { [string]: Vector2 } = {}

local function registerImage(entry: SpriteSheets.Image?)
	if entry and entry.image ~= "" and entry.size then
		IMAGE_SIZES[entry.image] = entry.size
	end
end

local function registerFighterSheet(sheet: SpriteSheets.FighterSprite)
	registerImage(sheet.effect)
	registerImage(sheet.hitEffect)
	registerImage(sheet.icon)
	registerImage(sheet.card)
	for _, img in sheet.ultimateEffects do
		registerImage(img)
	end
end

for _, sheet in SpriteSheets.heroes do
	registerFighterSheet(sheet)
end
for _, sheet in SpriteSheets.enemies do
	registerFighterSheet(sheet)
end
for _, pet in SpriteSheets.pets do
	registerImage(pet.portrait)
	registerImage(pet.picture)
	for _, img in pet.skillEffects do
		registerImage(img)
	end
end

function MirrorLayer.reflectPos(pos: UDim2): UDim2
	return UDim2.new(1 - pos.X.Scale, -pos.X.Offset, pos.Y.Scale, pos.Y.Offset)
end

function MirrorLayer.unmirrorPose(pose: FighterScene.Pose): FighterScene.Pose
	if pose.rectSize.X < 0 then
		return {
			image = pose.image,
			rectOffset = Vector2.new(pose.rectOffset.X + pose.rectSize.X, pose.rectOffset.Y),
			rectSize = Vector2.new(-pose.rectSize.X, pose.rectSize.Y),
			size = pose.size,
		}
	end
	return pose
end

local function syncGuiBase(src: GuiObject, dst: GuiObject)
	local a = src.AnchorPoint
	local p = src.Position
	dst.AnchorPoint = Vector2.new(1 - a.X, a.Y)
	dst.Position = UDim2.new(1 - p.X.Scale, -p.X.Offset, p.Y.Scale, p.Y.Offset)
	dst.Size = src.Size
	dst.Rotation = -src.Rotation
	dst.Visible = src.Visible
	dst.ZIndex = src.ZIndex
	dst.BackgroundColor3 = src.BackgroundColor3
	dst.BackgroundTransparency = src.BackgroundTransparency
	dst.BorderSizePixel = src.BorderSizePixel
	dst.BorderColor3 = src.BorderColor3
	dst.ClipsDescendants = src.ClipsDescendants
end

local function flipAlignment(align: Enum.TextXAlignment): Enum.TextXAlignment
	if align == Enum.TextXAlignment.Left then
		return Enum.TextXAlignment.Right
	elseif align == Enum.TextXAlignment.Right then
		return Enum.TextXAlignment.Left
	end
	return align
end

local function syncProperties(src: Instance, dst: Instance)
	if src:IsA("ImageLabel") and dst:IsA("ImageLabel") then
		syncGuiBase(src, dst)
		dst.Image = src.Image
		dst.ImageColor3 = src.ImageColor3
		dst.ImageTransparency = src.ImageTransparency
		dst.ScaleType = src.ScaleType
		dst.ResampleMode = src.ResampleMode
		dst.SliceCenter = src.SliceCenter
		dst.SliceScale = src.SliceScale
		local sz = src.ImageRectSize
		if sz ~= Vector2.zero then
			local off = src.ImageRectOffset
			dst.ImageRectOffset = Vector2.new(off.X + sz.X, off.Y)
			dst.ImageRectSize = Vector2.new(-sz.X, sz.Y)
		else
			local pix = IMAGE_SIZES[src.Image]
			if pix then
				dst.ImageRectOffset = Vector2.new(pix.X, 0)
				dst.ImageRectSize = Vector2.new(-pix.X, pix.Y)
			else
				dst.ImageRectOffset = Vector2.zero
				dst.ImageRectSize = Vector2.zero
			end
		end
	elseif src:IsA("CanvasGroup") and dst:IsA("CanvasGroup") then
		syncGuiBase(src, dst)
		dst.GroupTransparency = src.GroupTransparency
		dst.GroupColor3 = src.GroupColor3
	elseif src:IsA("TextLabel") and dst:IsA("TextLabel") then
		syncGuiBase(src, dst)
		dst.Text = src.Text
		dst.Font = src.Font
		dst.TextScaled = src.TextScaled
		dst.TextSize = src.TextSize
		dst.TextWrapped = src.TextWrapped
		dst.RichText = src.RichText
		dst.TextColor3 = src.TextColor3
		dst.TextTransparency = src.TextTransparency
		dst.TextStrokeColor3 = src.TextStrokeColor3
		dst.TextStrokeTransparency = src.TextStrokeTransparency
		dst.TextXAlignment = flipAlignment(src.TextXAlignment)
		dst.TextYAlignment = src.TextYAlignment
	elseif src:IsA("Frame") and dst:IsA("Frame") then
		syncGuiBase(src, dst)
	elseif src:IsA("UIScale") and dst:IsA("UIScale") then
		dst.Scale = src.Scale
	elseif src:IsA("UICorner") and dst:IsA("UICorner") then
		dst.CornerRadius = src.CornerRadius
	elseif src:IsA("UIStroke") and dst:IsA("UIStroke") then
		dst.Color = src.Color
		dst.Thickness = src.Thickness
		dst.Transparency = src.Transparency
		dst.ApplyStrokeMode = src.ApplyStrokeMode
		dst.LineJoinMode = src.LineJoinMode
		dst.Enabled = src.Enabled
	elseif src:IsA("UIGradient") and dst:IsA("UIGradient") then
		dst.Color = src.Color
		dst.Transparency = src.Transparency
		dst.Enabled = src.Enabled
		dst.Offset = Vector2.new(-src.Offset.X, src.Offset.Y)
		dst.Rotation = (180 - src.Rotation) % 360
	elseif src:IsA("UIAspectRatioConstraint") and dst:IsA("UIAspectRatioConstraint") then
		dst.AspectRatio = src.AspectRatio
		dst.AspectType = src.AspectType
		dst.DominantAxis = src.DominantAxis
	end
end

local function makeClone(src: Instance): Instance?
	local className = src.ClassName
	if
		className == "Frame"
		or className == "ImageLabel"
		or className == "CanvasGroup"
		or className == "TextLabel"
		or className == "UIScale"
		or className == "UICorner"
		or className == "UIStroke"
		or className == "UIGradient"
		or className == "UIAspectRatioConstraint"
	then
		local dst = Instance.new(className)
		dst.Name = src.Name
		syncProperties(src, dst)
		return dst
	end
	return nil
end

function MirrorLayer.create(parent: Frame, name: string): Mirror
	local virtual = Instance.new("Frame")
	virtual.Name = name .. "Virtual"
	virtual.BackgroundTransparency = 1
	virtual.Size = UDim2.fromScale(1, 1)
	virtual.Visible = false
	virtual.Parent = parent

	local display = Instance.new("Frame")
	display.Name = name .. "Display"
	display.BackgroundTransparency = 1
	display.Size = UDim2.fromScale(1, 1)
	display.ZIndex = 1
	display.Parent = parent

	local clones: { [Instance]: Instance } = {}

	local function ensureClone(src: Instance): Instance?
		if src == virtual then
			return display
		end
		local existing = clones[src]
		if existing then
			return existing
		end
		local parentSrc = src.Parent
		if not parentSrc or (parentSrc ~= virtual and not parentSrc:IsDescendantOf(virtual)) then
			return nil
		end
		local parentDst = ensureClone(parentSrc)
		if not parentDst then
			return nil
		end
		local dst = makeClone(src)
		if not dst then
			return nil
		end
		dst.Parent = parentDst
		clones[src] = dst
		return dst
	end

	local function removeClone(src: Instance)
		local dst = clones[src]
		if dst then
			clones[src] = nil
			dst:Destroy()
		end
	end

	local addedConn = virtual.DescendantAdded:Connect(function(descendant)
		ensureClone(descendant)
	end)

	local removingConn = virtual.DescendantRemoving:Connect(function(descendant)
		removeClone(descendant)
	end)

	local function syncTree(node: Instance)
		for _, child in node:GetChildren() do
			local dst = ensureClone(child)
			if dst then
				syncProperties(child, dst)
				syncTree(child)
			end
		end
	end

	local function sync()
		if #virtual:GetChildren() == 0 then
			if next(clones) ~= nil then
				for src, dst in clones do
					clones[src] = nil
					dst:Destroy()
				end
			end
			return
		end
		-- Prune any detached sources (e.g. deferred removal).
		for src, dst in clones do
			if not src.Parent or not src:IsDescendantOf(virtual) then
				clones[src] = nil
				dst:Destroy()
			end
		end
		syncTree(virtual)
	end

	local function clear()
		virtual:ClearAllChildren()
		for src, dst in clones do
			clones[src] = nil
			dst:Destroy()
		end
		display:ClearAllChildren()
	end

	local function destroy()
		addedConn:Disconnect()
		removingConn:Disconnect()
		clear()
		virtual:Destroy()
		display:Destroy()
	end

	return {
		virtual = virtual,
		display = display,
		sync = sync,
		displayOf = ensureClone,
		clear = clear,
		destroy = destroy,
	}
end

return MirrorLayer
