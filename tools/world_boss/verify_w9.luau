-- Run on a Studio playtest client. Uses the real scene on an isolated layer.
local client = game.Players.LocalPlayer.PlayerScripts.Client.Battle
local registry = require(client.Bosses.OriginScenes)
local galaxy = require(client.Bosses.GalaxyCollapse)
local sheets = require(game.ReplicatedStorage.Features.Sprites.SpriteSheets)
local view = require(client.FighterView)
local scale = UDim2.fromScale
local root = Instance.new("Frame")
root.Size = scale(1, 1)
root.Position = scale(4, 4)
root.Parent = game.Players.LocalPlayer.PlayerGui.Battle.Backdrop.Canvas
local function run()
	local pieces = {}
	for name, art in sheets.enemies.Infinity.ultimateEffects do
		pieces[name] = view.imageArt(art, 1)
	end
	assert(registry.has("Infinity"), "missing Infinity registration")
	local function cast(twisted, count, interrupt)
		local holder = Instance.new("Frame")
		holder.Size = scale(1, 1)
		holder.Parent = root
		local impacts, heals, landed = 0, 0, {}
		local s = {
			effectLayer = holder,
			groundLayer = holder,
			pieces = pieces,
			holdPose = function(seconds)
				assert(seconds > 1 and seconds <= 1.5, "pose outside cast")
			end,
			onHero = function(offset)
				return scale(0.68 + offset.X * 0.08, 0.7 - offset.Y * 0.26)
			end,
			impact = function()
				impacts += 1
			end,
			heal = function()
				heals += 1
			end,
			knockBack = function() end,
			targets = {},
			hits = {},
		}
		local start = os.clock()
		for i = 1, count do
			local spot = { center = scale(0.63 - 0.09 * i, 0.62), height = 0.18, width = 0.06 }
			s.targets[i] = spot
			s.hits[i] = {
				target = i,
				spot = spot,
				land = function()
					table.insert(landed, { index = i, time = os.clock() - start })
				end,
			}
		end
		registry.play(s, "Infinity", { awakened = twisted, count = 0 })
		if interrupt then
			holder:ClearAllChildren()
		else
			assert(
				holder:FindFirstChild("GalaxyCollapse") and holder:FindFirstChild("DeepSpace"),
				"missing effect layers"
			)
		end
		return function()
			assert(#holder:GetChildren() == 0, "scene cleanup")
			if interrupt then
				assert(#landed + impacts + heals == 0, "callbacks after arena changed")
				return
			end
			assert(impacts == 1 and heals == 1 and #landed == count, "cast totals")
			for i, hit in landed do
				assert(hit.index == i and hit.time >= 1 and hit.time < 1.5, "hit timing or order")
			end
		end
	end
	local checks = { cast(false, 4, false), cast(true, 1, false), cast(true, 4, true) }
	-- Check each marker, then combine the ultimate with
	-- another bolt to the same target before the ultimate lands.
	local function fighter(side, id, index)
		return view.create({
			id = index,
			side = side,
			defId = id,
			x = 4 + index,
			slot = index,
			hp = 100,
			maxHp = 100,
			energy = 0,
			ranged = true,
		}, root, false)
	end
	local hero = fighter("Hero", "AzureMarvel", 1)
	local boss = fighter("Enemy", "Infinity", 1)
	local twin = fighter("Enemy", "InfinityTwin", 2)
	local halo = Instance.new("Frame")
	halo.Size = scale(1, 1)
	halo.Parent = root
	galaxy.form(halo, boss, twin)
	local art = sheets.enemies.Infinity.ultimateEffects
	for count, name in { "star", "starLine", "starTriangle" } do
		view.setStars(hero, count)
		assert(hero.statusRow.Stars.Mark.Image == art[name].image, "wrong glyph")
	end
	local diamond, circle, burst = false, false, false
	hero.statusRow.ChildAdded:Connect(function(plate)
		if plate.Name ~= "Stars" then
			return
		end
		local glyph = plate:WaitForChild("Mark", 0.5)
		if glyph and glyph.Image == art.starDiamond.image then
			diamond = true
			glyph:GetPropertyChangedSignal("Image"):Connect(function()
				circle = glyph.Image == art.starCircle.image
			end)
		end
	end)
	hero.root.ChildAdded:Connect(function(item)
		if item.Name == "Constellation" then
			burst = true
		end
	end)
	galaxy.mark(hero, 0, true, 0)
	local delay = galaxy.burstDelay(hero)
	assert(delay > 1 and delay < 1.5, "fourth-star hit outside cast")
	galaxy.mark(hero, 1, false, 0.18)
	task.wait(0.61)
	assert(hero.statusRow.Stars.Count.Text == "3/4", "premature bolt")
	assert(math.abs(twin.sprite.ImageTransparency - 0.35) < 0.001, "ghost opacity")
	local tint = twin.sprite.ImageColor3
	view.takeHit(twin, 80)
	task.wait(0.16)
	assert(twin.sprite.ImageColor3 == tint and tint.B > tint.R, "tint after hit")
	galaxy.release(halo, twin, { hero, boss, twin })
	task.wait(1.95)
	assert(diamond, "fourth mark never appeared")
	assert(circle, "fourth mark never closed")
	assert(burst, "new Twin mark suppressed the burst")
	assert(hero.statusRow.Stars.Count.Text == "1/4", "lost mark after burst")
	assert(#halo:GetChildren() == 0, "twin effects leaked")
	for _, check in checks do
		check()
	end
	return "W9 four heroes, solo, interruption, hit timing, star cycle, Twin tint and cleanup passed"
end
local ok, message = pcall(run)
root:Destroy()
assert(ok, message)
return message
