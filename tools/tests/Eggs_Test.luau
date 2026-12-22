-- How many eggs the game gives (docs/PETS.md, "Egg rate"). Run in Studio's UnitTest runner or on a
-- playtest server; everything runs on plain saves.
return function(t)
	local server = game.ServerScriptService.Server
	local F = game.ReplicatedStorage.Features
	local BondConfig = require(F.Bond.BondConfig)
	local PetConfig = require(F.Pets.PetConfig)
	local Progress = require(server.PlayerData.Progress)
	local Waves = require(F.Battle.Waves)

	-- A loaded save that has already cleared up to `bestWave`.
	local function save(bestWave)
		local d = Progress.template()
		Progress.normalize(d)
		d.bestWave = bestWave
		return d
	end
	local function same(what, got, want)
		if got ~= want then
			error(`{what}: got {got}, want {want}`, 2)
		end
	end

	t.test("a boss wave drops an egg about as often as BOSS_EGG_CHANCE", function()
		local d = save(1000)
		local clears, eggs = 20000, 0
		for _ = 1, clears do
			eggs += Progress.clearWave(d, 5).eggs
		end
		same("eggs in the save", d.eggs, eggs)
		-- Within 5 standard deviations, so a right rate all but never fails.
		local chance = PetConfig.BOSS_EGG_CHANCE
		local want = clears * chance * PetConfig.BOSS_EGGS
		local spread = 5 * math.sqrt(clears * chance * (1 - chance)) * PetConfig.BOSS_EGGS
		if math.abs(eggs - want) > spread then
			error(`{eggs} eggs from {clears} boss waves, want {want} give or take {math.ceil(spread)}`)
		end
	end)

	t.test("other waves never drop one", function()
		local d = save(1000)
		for wave = 1, 500 do
			if not Waves.isBossWave(wave) then
				same(`wave {wave}`, Progress.clearWave(d, wave).eggs, 0)
			end
		end
		same("eggs in the save", d.eggs, 0)
	end)

	t.test("milestone eggs always come, the first time only", function()
		for wave, count in PetConfig.MILESTONE_EGGS do
			local d = save(wave - 1)
			local first = Progress.clearWave(d, wave)
			same(`wave {wave} first`, first.milestoneEggs, count)
			t.expect.truthy(first.eggs >= count)
			same(`wave {wave} again`, Progress.clearWave(d, wave).milestoneEggs, 0)
		end
	end)

	t.test("a hero's whole Bond gives 3 eggs", function()
		local total = 0
		for _, reward in BondConfig.MILESTONES do
			total += reward.eggs or 0
		end
		same("eggs", total, 3)
	end)
end
