-- Run on a Studio playtest client. Uses the real scene on an isolated layer.
local client = game.Players.LocalPlayer.PlayerScripts.Client.Battle
local registry = require(client.Bosses.OriginScenes)
local pillars = require(client.Bosses.PillarsOfCreation)
local sheets = require(game.ReplicatedStorage.Features.Sprites.SpriteSheets)
local view = require(client.FighterView)
local scale = UDim2.fromScale
local root = Instance.new("Frame")
root.Size = scale(1, 1)
root.Position = scale(4, 4)
root.Parent = game.Players.LocalPlayer.PlayerGui.Battle.Backdrop.Canvas
local function run()
	local pieces = {}
	for name, art in sheets.enemies.TheAboveAll.ultimateEffects do
		pieces[name] = view.imageArt(art, 1)
	end
	assert(registry.has("TheAboveAll"), "missing TheAboveAll registration")
	local function cast(fall, count, interrupt)
		local holder = Instance.new("Frame")
		holder.Size = scale(1, 1)
		holder.Parent = root
		local impacts, heals, landed = 0, 0, {}
		local s = {
			effectLayer = holder,
			groundLayer = holder,
			pieces = pieces,
			hero = { height = 0.26 },
			home = function()
				return scale(0.68, 0.7)
			end,
			holdPose = function(seconds)
				assert(seconds > 0.6 and seconds <= 1.5, "pose outside cast")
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
		local moving = Instance.new("Frame")
		moving.Parent = root
		moving.Position = s.targets[1].center + scale(0, 0.09)
		s.targets[1].root = moving
		if fall then
			pillars.fall(s)
		else
			registry.play(s, "TheAboveAll", { awakened = count == 1, count = 0 })
		end
		local checkLock
		if interrupt then
			holder:ClearAllChildren()
		elseif not fall then
			local first = holder.PillarsOfCreation.Lock
			moving.Position = scale(0.71, 0.75)
			checkLock = function()
				assert(math.abs(first.Position.X.Scale - 0.71) < 0.001, "lost the dashing target")
			end
		end
		return {
			tracking = checkLock,
			finish = function()
				assert(#holder:GetChildren() == 0, "scene cleanup")
				if interrupt then
					assert(#landed + impacts + heals == 0, "callbacks after arena changed")
					return
				end
				assert(impacts == 1 and heals == 1 and #landed == count, "cast totals")
				local low, high = if fall then 0.32 else 1.04, if fall then 0.65 else 1.6
				local seen = {}
				for _, hit in landed do
					assert(not seen[hit.index] and hit.time >= low and hit.time < high, "repeat or mistimed hit")
					seen[hit.index] = true
				end
			end,
		}
	end
	local checks = {}
	for _, fall in { false, true } do
		table.insert(checks, cast(fall, 4, false))
		table.insert(checks, cast(fall, 1, false))
		table.insert(checks, cast(fall, 4, true))
	end
	local layer = Instance.new("Frame")
	layer.Size = scale(1, 1)
	layer.Parent = root
	local rest = scale(0.68, 0.71)
	local boss = {
		art = sheets.enemies.TheAboveAll,
		info = { side = "Enemy", defId = "TheAboveAll" },
		root = Instance.new("Frame"),
		height = 0.25,
	}
	boss.root.Parent = root
	boss.root.Position = rest
	pillars.charge(layer, boss, 0.35)
	local charge = layer.FinalJudgement
	pillars.charge(layer, boss, 0.81)
	assert(charge == layer.FinalJudgement and #layer:GetChildren() == 1, "duplicate sun")
	local rays = 0
	pillars.split(layer, rest, pieces.split, 0.18)
	for i = 1, 2 do
		local target = Instance.new("Frame")
		target.Position = scale(0.52 - 0.12 * i, 0.71)
		target.Parent = root
		pillars.ray(layer, rest, { root = target, height = 0.18 }, pieces.split, 0.18, i, function()
			rays += 1
		end)
	end
	task.wait(0.17)
	assert(rays == 0, "Prism rays landed before primary hit")
	for _, check in checks do
		if check.tracking then
			check.tracking()
		end
	end
	task.wait(0.55)
	assert(rays == 2, "Prism ray contacts")
	assert(boss.root.Position.Y.Scale < rest.Y.Scale - 0.06, "boss did not rise")
	pillars.close(layer, layer, boss, true)
	pillars.close(layer, layer, boss, false)
	assert(not charge.Parent and layer.JudgementBroken.Sphere, "missing sphere")
	task.wait(0.35)
	assert(
		layer.JudgementBroken:FindFirstChild("Shard") and not layer.JudgementBroken:FindFirstChild("Sphere"),
		"sphere did not shatter"
	)
	task.wait(1.48)
	assert(#layer:GetChildren() == 0 and boss.root.Position == rest, "judgement cleanup")
	for _, check in checks do
		check.finish()
	end
	return "W10 four heroes, survivor, interruption, tracking, hit timing, split, charge, break, fall and cleanup passed"
end
local ok, message = pcall(run)
root:Destroy()
assert(ok, message)
return message
