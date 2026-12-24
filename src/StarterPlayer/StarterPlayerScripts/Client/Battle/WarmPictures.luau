--!strict
-- Keeps a fight's pictures ready to show. A preloaded picture still takes about 0.33 s to appear the
-- first time it's on screen, and a hit burst only lasts 0.3 s, so the first burst of each kind of
-- fighter was never seen (measured in Studio, 2026-12-24). A one-pixel, all but see-through copy of a
-- picture, on screen behind the map, gets that over with before the burst, as in SummonReveal.
--
-- A copy hides once its picture has loaded: the picture stays ready (measured over a minute), and a
-- hundred copies on screen would add a third to what the battle draws each frame.
--
-- `fight` starts over with a new battle's pictures, which stay until the next battle. `add` brings
-- those of the enemies that come later: the next wave's as a wave is cleared, and any other enemy's
-- as it arrives. Infinite's waves never stop bringing new ones, so only the MAX_ADDED used last are
-- kept.

local WarmPictures = {}

-- About two waves' worth.
local MAX_ADDED = 96
-- How often the copies on screen are checked, in seconds.
local CHECK_TIME = 0.1

local layer: Frame? = nil
-- The copies of the pictures the battle started with, and of those added since.
local own: { [string]: ImageLabel } = {}
local added: { [string]: ImageLabel } = {}
-- The added pictures, the one used longest ago first.
local order: { string } = {}
-- The copies on screen, whose pictures are still loading.
local loading: { [ImageLabel]: boolean } = {}
local checking = false

local function check()
	while next(loading) do
		task.wait(CHECK_TIME)
		for copy in loading do
			if copy.IsLoaded then
				copy.Visible = false
				loading[copy] = nil
			end
		end
	end
	checking = false
end

-- Puts a copy on screen until its picture has loaded.
local function warm(copy: ImageLabel)
	copy.Visible = true
	loading[copy] = true
	if not checking then
		checking = true
		task.spawn(check)
	end
end

local function drop(copy: ImageLabel)
	loading[copy] = nil
	copy:Destroy()
end

local function copyOf(image: string): ImageLabel
	local copy = Instance.new("ImageLabel")
	copy.Name = "Copy"
	copy.BackgroundTransparency = 1
	copy.Size = UDim2.fromOffset(1, 1)
	copy.ImageTransparency = 0.99
	copy.Image = image
	copy.Parent = layer
	return copy
end

-- Makes the layer for the copies in the battle's canvas, behind everything else there.
function WarmPictures.start(canvas: Frame)
	local frame = Instance.new("Frame")
	frame.Name = "Warm"
	frame.BackgroundTransparency = 1
	frame.Size = UDim2.fromScale(1, 1)
	frame.ZIndex = 0
	frame.Parent = canvas
	layer = frame
end

-- A new battle: keeps these pictures until the next one, and drops every other copy.
function WarmPictures.fight(images: { string })
	local before, extra = own, added
	own, added = {}, {}
	table.clear(order)
	for _, image in images do
		if image ~= "" and own[image] == nil then
			local copy = before[image] or extra[image] or copyOf(image)
			before[image], extra[image] = nil, nil
			own[image] = copy
			warm(copy)
		end
	end
	for _, copies in { before, extra } do
		for _, copy in copies do
			drop(copy)
		end
	end
end

-- Pictures the battle needs from now on.
function WarmPictures.add(images: { string })
	for _, image in images do
		if image == "" or own[image] then
			continue
		end
		local at = table.find(order, image)
		if at then
			table.remove(order, at)
		else
			local copy = copyOf(image)
			added[image] = copy
			warm(copy)
		end
		table.insert(order, image)
	end
	while #order > MAX_ADDED do
		local oldest = table.remove(order, 1) :: string
		drop(added[oldest])
		added[oldest] = nil
	end
end

return WarmPictures
