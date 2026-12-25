-- The Emperor God event's art (docs/EMPEROR_GOD.md, batch EG1). Run on a Studio playtest's Client.
-- Checks that the skin's sheet can stand in for Dr Demise's everywhere (poses, height, every piece
-- Doom's Judgement looks up), that the boss is as big as Dr Demise's raid self, and that the gear, the
-- arena and every picture are uploaded and load.
local replicated = game:GetService("ReplicatedStorage")
local player = game:GetService("Players").LocalPlayer
local Sheets = require(replicated.Features.Sprites.SpriteSheets)

local MAX_IMAGE = 1024
local LOAD_TIME = 40 -- seconds

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end

local pictures = {} -- id = what it is
local function picture(image, what)
	check(typeof(image) == "string" and image:match("^rbxassetid://%d+$") ~= nil, what .. " isn't uploaded")
	pictures[image] = what
end
local function piece(entry, what)
	check(entry ~= nil, what .. " is missing")
	if entry then
		picture(entry.image, what)
		check(entry.size.X <= MAX_IMAGE and entry.size.Y <= MAX_IMAGE, what .. " is bigger than Roblox keeps")
	end
end

local function fighter(art, name, twin)
	check(art ~= nil, name .. " has no sheet")
	if not art then
		return
	end
	for index, image in art.images do
		picture(image, `{name} sheet {index}`)
	end
	check(#art.idle == 2 and art.attack and art.ultimate and art.hit and art.death, name .. " lacks a pose")
	check(
		math.abs(art.bodySize.Y - twin.bodySize.Y) <= 2,
		`{name} is {art.bodySize.Y} tall, Dr Demise {twin.bodySize.Y}`
	)
	for _, key in { "effect", "hitEffect", "icon", "card" } do
		piece(art[key], name .. " " .. key)
	end
	for key, entry in art.ultimateEffects do
		piece(entry, `{name} {key}`)
	end
end

local skin, boss = Sheets.heroes.EmperorGod, Sheets.enemies.EmperorGodBoss
fighter(skin, "The skin", Sheets.heroes.DrDemice)
fighter(boss, "The boss", Sheets.enemies.RaidDrDemise)
-- Every piece of Doom's Judgement has a golden one.
for key, green in Sheets.heroes.DrDemice.ultimateEffects do
	local gold = skin and skin.ultimateEffects[key]
	check(gold ~= nil, `the skin has no golden {key}`)
	check(gold == nil or gold.image ~= green.image, `the skin's {key} is still the green one`)
end
-- The seal and its dark twin lie on each other in the fight.
if boss then
	local lit, dark = boss.ultimateEffects.seal, boss.ultimateEffects.sealDark
	check(lit and dark and (lit.size - dark.size).Magnitude <= 2, "the dark seal isn't the seal's size")
end
for _, id in { "EmperorsHand", "EmperorsScepter", "MaskOfTheEmperorGod", "EmperorsRegalia", "GoldenCrescent" } do
	local icon = Sheets.gear[id]
	check(icon ~= nil, id .. " has no picture")
	if icon then
		picture(icon.image, id)
	end
end
piece(Sheets.backgrounds.EmperorGodMap, "The arena")

-- PreloadAsync reports failure even for pictures the game shows, so show them all and wait.
local gui = Instance.new("ScreenGui")
gui.Name = "EmperorGodArtCheck"
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
local labels, count = {}, 0
for image, what in pictures do
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(0.1, 0.16)
	label.Position = UDim2.fromScale(0.1 * (count % 10), 0.16 * (count // 10))
	label.ScaleType = Enum.ScaleType.Fit
	label.Image = image
	label.Parent = gui
	labels[label] = what
	count += 1
end
gui.Parent = player.PlayerGui
local deadline = os.clock() + LOAD_TIME
local waiting = count
while waiting > 0 and os.clock() < deadline do
	task.wait(0.25)
	waiting = 0
	for label in labels do
		if not label.IsLoaded then
			waiting += 1
		end
	end
end
for label, what in labels do
	check(label.IsLoaded, what .. " didn't load")
end
gui:Destroy()

if #problems > 0 then
	return `{#problems} of {checks} checks failed: {table.concat(problems, "; ")}`
end
return `OK: {checks} checks, {count} pictures loaded`
