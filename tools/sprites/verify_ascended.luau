-- Run on a Studio playtest client after recording an ascended art batch.
-- Checks every wired form, including ones whose kit ships in a later batch.
local replicated = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local sprites = replicated.Features.Sprites
local HeroArt = require(sprites.HeroArt)
local Sheets = require(sprites.SpriteSheets)
local FighterView = require(player.PlayerScripts.Client.Battle.FighterView)

local heroes, inherited, overrides = 0, 0, 0
local labels, pending = {}, {}
local function track(id, key)
	assert(id:match("^rbxassetid://%d+$"), key .. " has an unrecorded image")
	if pending[id] then
		return
	end
	local image = Instance.new("ImageLabel")
	image.Image = id
	table.insert(labels, image)
	pending[id] = key
end

for key, sheet in Sheets.heroes do
	local id = key:match("^(.*)_A$")
	if not id then
		continue
	end
	local base = HeroArt.of(id, false)
	assert(base and base ~= sheet and HeroArt.of(id, true) == sheet, key)
	assert(#sheet.idle > 0 and sheet.attack and sheet.ultimate and sheet.hit and sheet.death, key)
	heroes += 1
	for _, image in sheet.images do
		track(image, key)
	end
	for _, part in { sheet.card, sheet.icon, sheet.effect, sheet.hitEffect } do
		track(part.image, key)
	end
	local pieces = FighterView.ultimatePieces({ info = { side = "Hero", defId = id, ascended = true }, art = sheet })
	for name, image in base.ultimateEffects do
		local replacement = sheet.ultimateEffects[name]
		if not replacement or replacement.image == "" then
			assert(pieces[name] and pieces[name].image == image.image, key .. " lost " .. name)
			inherited += 1
		end
	end
	for name, image in sheet.ultimateEffects do
		track(image.image, key)
		assert(pieces[name] and pieces[name].image == image.image, key .. " did not override " .. name)
		overrides += 1
	end
end

assert(heroes > 0, "No ascended sheets in this build")
-- As in BattleView, use labels for private images.
game:GetService("ContentProvider"):PreloadAsync(labels, function(id, status)
	if status == Enum.AssetFetchStatus.Success then
		pending[id] = nil
	end
end)
for _, image in labels do
	image:Destroy()
end
local failures = {}
for id, key in pending do
	table.insert(failures, key .. " " .. id)
end
assert(#failures == 0, table.concat(failures, ", "))
return { heroes = heroes, images = #labels, inherited = inherited, ascendedPieces = overrides }
