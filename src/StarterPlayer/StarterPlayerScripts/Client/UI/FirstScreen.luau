--!strict
-- The pictures the player can see right now: every image that's shown, has a size, isn't see-through
-- and is on screen, inside every ancestor that clips (a preload's warm copy doesn't count).
-- The loading screen waits for these (docs/CODEX_TALK.md, Problem 3), so it lifts on a screen
-- that's whole, whatever that screen is (a new player's welcome, or a returning player's battle).

local FirstScreen = {}

-- The part of the screen a node's children can show in: the screen, cut down by every ancestor that
-- clips (a scrolling list, a clipped panel).
type Rect = { min: Vector2, max: Vector2 }

local function walk(node: Instance, clip: Rect, found: { [string]: boolean })
	local inner = clip
	if node:IsA("LayerCollector") then
		if not node.Enabled then
			return
		end
	elseif node:IsA("GuiObject") then
		if not node.Visible then
			return
		end
		local at = node.AbsolutePosition
		local size = node.AbsoluteSize
		local far = at + size
		if (node:IsA("ImageLabel") or node:IsA("ImageButton")) and node.Name ~= "Warm" then
			local image = (node :: any).Image :: string
			local shows = size.X > 0
				and size.Y > 0
				and at.X < clip.max.X
				and at.Y < clip.max.Y
				and far.X > clip.min.X
				and far.Y > clip.min.Y
			if image ~= "" and (node :: any).ImageTransparency < 1 and shows then
				found[image] = true
			end
		end
		if node.ClipsDescendants or node:IsA("ScrollingFrame") then
			inner = { min = clip.min:Max(at), max = clip.max:Min(far) }
			if inner.min.X >= inner.max.X or inner.min.Y >= inner.max.Y then
				return
			end
		end
	end
	for _, child in node:GetChildren() do
		walk(child, inner, found)
	end
end

-- The images shown under `root` (the PlayerGui), leaving out anything under `skip` (the loading
-- screen itself).
function FirstScreen.images(root: Instance, skip: { Instance }): { string }
	local camera = workspace.CurrentCamera
	local screen: Rect = {
		min = Vector2.zero,
		max = if camera then camera.ViewportSize else Vector2.new(math.huge, math.huge),
	}
	local found: { [string]: boolean } = {}
	for _, child in root:GetChildren() do
		if not table.find(skip, child) then
			walk(child, screen, found)
		end
	end
	local list = {}
	for image in found do
		table.insert(list, image)
	end
	return list
end

-- Every picture under `root`, shown or not: what the menus built so far will show as they open.
function FirstScreen.every(root: Instance): { string }
	local found: { [string]: boolean } = {}
	local list = {}
	for _, node in root:GetDescendants() do
		if node:IsA("ImageLabel") or node:IsA("ImageButton") then
			local image = (node :: any).Image :: string
			if image ~= "" and not found[image] then
				found[image] = true
				table.insert(list, image)
			end
		end
	end
	return list
end

return FirstScreen
