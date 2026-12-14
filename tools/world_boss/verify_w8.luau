-- Run on a Studio playtest client. Uses the real scene on an isolated layer.
local client = game.Players.LocalPlayer.PlayerScripts.Client.Battle
local registry = require(client.Bosses.OriginScenes)
local eater = require(client.Bosses.PlanetEater)
local sheets = require(game.ReplicatedStorage.Features.Sprites.SpriteSheets)
local view = require(client.FighterView)
local scale = UDim2.fromScale
local root = Instance.new("Frame")
root.Size = scale(1, 1)
root.Position = scale(4, 4)
root.Parent = game.Players.LocalPlayer.PlayerGui.Battle.Backdrop.Canvas
local function run()
	local pieces = {}
	for name, art in sheets.enemies.Galaxus.ultimateEffects do
		pieces[name] = view.imageArt(art, 1)
	end
	assert(registry.has("Galaxus"), "missing Galaxus registration")
	local function cast(titan, count, interrupt)
		local holder = Instance.new("Frame")
		holder.Size = scale(1, 1)
		holder.Parent = root
		local impacts, heals, landed, transforms = 0, 0, {}, 0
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
		registry.play(s, "Galaxus", { awakened = titan, count = 0 })
		eater.afterCast(holder, function()
			transforms += 1
		end)
		if interrupt then
			holder:ClearAllChildren()
		else
			assert(holder:FindFirstChild("PlanetEater") and holder:FindFirstChild("Eclipse"), "missing effect layers")
		end
		return function()
			assert(#holder:GetChildren() == 0, "scene cleanup")
			if interrupt then
				assert(#landed + transforms + impacts + heals == 0, "callbacks after arena changed")
				return
			end
			assert(impacts == 1 and heals == 1 and transforms == 1 and #landed == count, "cast totals")
			for i, hit in landed do
				assert(hit.index == i and hit.time >= 1 and hit.time < 1.6, "hit timing or order")
			end
		end
	end
	local checks = { cast(false, 4, false), cast(true, 1, false), cast(true, 4, true) }
	task.wait(2.6)
	for _, check in checks do
		check()
	end
	return "W8 normal, solo Titan, interruption, contact timing and cleanup passed"
end
local ok, message = pcall(run)
root:Destroy()
assert(ok, message)
return message
