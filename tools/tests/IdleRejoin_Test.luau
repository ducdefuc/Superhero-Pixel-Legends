-- The idle rejoin's rules (docs/IDLE_REJOIN.md): how long a player has been idle, and what goes on
-- after the rejoin. Run in Studio's UnitTest runner or on a playtest server.
return function(t)
	local F = game.ReplicatedStorage.Features
	local server = game.ServerScriptService.Server
	local IdleClock = require(F.Idle.IdleClock)
	local IdleConfig = require(F.Idle.IdleConfig)
	local Raids = require(F.Raids.RaidsDefinitions)
	local StoryDefinitions = require(F.Story.StoryDefinitions)
	local Passes = require(F.Shop.Passes)
	local ResumeData = require(server.Idle.ResumeData)
	local Progress = require(server.PlayerData.Progress)
	local expect = t.expect

	local FIRST = StoryDefinitions.key(1, 1, 1)
	local SECOND = StoryDefinitions.key(1, 1, 2)

	-- A save that has won 1-1-1 on Normal.
	local function save()
		local data = Progress.template()
		data.story.Normal = { [FIRST] = 3 }
		return data
	end
	local function fill(data)
		for index = 1, Passes.gearBag(data) do
			data.gear[index] = { id = index }
		end
	end
	local function raid(won)
		return { boss = Raids.BOSSES[1], difficulty = 1, squad = { "A", "B" }, useActiveTeam = true, won = won }
	end

	-- The clock reads the same whichever way Idled counts its time.
	t.test("idle time that already has the first 2 minutes is used as it is", function()
		local clock = IdleClock.new()
		expect.equal(IdleClock.fired(clock, 120, 1000), 120)
		expect.equal(IdleClock.fired(clock, 150, 1030), 150)
	end)
	t.test("idle time counted from the 2 minute mark gets the 2 minutes added", function()
		local clock = IdleClock.new()
		expect.equal(IdleClock.fired(clock, 0, 1000), 120)
		expect.equal(IdleClock.fired(clock, 30, 1030), 150)
	end)
	t.test("a new idle spell is judged afresh", function()
		local clock = IdleClock.new()
		IdleClock.fired(clock, 0, 1000)
		expect.equal(IdleClock.fired(clock, 120, 1000 + IdleConfig.IDLED_GAP + 1), 120)
	end)
	t.test("the times leave room before the kick", function()
		expect.truthy(IdleConfig.READY_AFTER < IdleConfig.FORCE_AFTER)
		expect.truthy(IdleConfig.FORCE_AFTER + IdleConfig.STUCK_AFTER + IdleConfig.RETRY_AFTER < 20 * 60)
	end)

	-- Story's AUTO.
	t.test("AUTO NEXT goes on with the stage after a win", function()
		local story = ResumeData.story(save(), FIRST, "Normal", true, "Next")
		expect.deepEqual(story, { key = SECOND, difficulty = "Normal", auto = "Next" })
	end)
	t.test("AUTO NEXT starts a stage cut short again", function()
		expect.equal(ResumeData.story(save(), FIRST, "Normal", nil, "Next").key, FIRST)
	end)
	t.test("AUTO REPEAT stays on its stage", function()
		expect.equal(ResumeData.story(save(), FIRST, "Normal", true, "Repeat").key, FIRST)
	end)
	t.test("story stops for AUTO off, a loss, a locked stage and a full bag", function()
		expect.equal(ResumeData.story(save(), FIRST, "Normal", true, "Off"), nil)
		expect.equal(ResumeData.story(save(), FIRST, "Normal", true, nil), nil)
		expect.equal(ResumeData.story(save(), FIRST, "Normal", false, "Repeat"), nil)
		expect.equal(ResumeData.story(save(), SECOND, "Normal", true, "Next"), nil)
		local full = save()
		fill(full)
		expect.equal(ResumeData.story(full, FIRST, "Normal", true, "Repeat"), nil)
	end)

	-- AUTO RAID.
	t.test("AUTO RAID goes on after a win and when cut short", function()
		local data = save()
		data.raids.auto = true
		local won = ResumeData.raid(data, raid(true))
		expect.equal(won.id, Raids.BOSSES[1].id)
		expect.equal(won.difficulty, "Normal")
		expect.equal(won.squad, nil)
		expect.truthy(ResumeData.raid(data, raid(nil)))
		local picked = raid(true)
		picked.useActiveTeam = nil
		expect.deepEqual(ResumeData.raid(data, picked).squad, { "A", "B" })
	end)
	t.test("raids stop for AUTO RAID off, a loss and a full bag", function()
		local data = save()
		data.raids.auto = false
		expect.equal(ResumeData.raid(data, raid(true)), nil)
		data.raids.auto = true
		expect.equal(ResumeData.raid(data, raid(false)), nil)
		fill(data)
		expect.equal(ResumeData.raid(data, raid(true)), nil)
	end)

	-- AUTO RECRUIT.
	t.test("a gem recruit carries over, the INFINITY tier never does", function()
		local recruit = { count = 10, banner = "Gold", pool = "Standard" }
		expect.deepEqual(ResumeData.recruit(recruit), recruit)
		expect.equal(ResumeData.recruit({ count = 10, banner = "Infinity", pool = "Standard" }), nil)
		-- On LIMITED, with the banner it was started on: AUTO RECRUIT stops if another one is up.
		local limited = { count = 10, banner = "Gold", pool = "Event", event = "EmperorGod" }
		expect.deepEqual(ResumeData.recruit(limited), limited)
		limited.event = "Nothing"
		expect.equal(ResumeData.recruit(limited).event, nil)
	end)
	t.test("a hidden AUTO RECRUIT stays hidden", function()
		local recruit = { count = 10, banner = "Gold", pool = "Standard", hidden = true }
		expect.deepEqual(ResumeData.recruit(recruit), recruit)
		local odd: any = { count = 10, banner = "Gold", pool = "Standard", hidden = "yes" }
		expect.equal(ResumeData.recruit(odd).hidden, nil)
	end)
	t.test("a recruit that isn't one is dropped", function()
		expect.equal(ResumeData.recruit(nil), nil)
		expect.equal(ResumeData.recruit("Gold"), nil)
		expect.equal(ResumeData.recruit({ count = 7, banner = "Gold", pool = "Standard" }), nil)
		expect.equal(ResumeData.recruit({ count = 0 / 0, banner = "Gold", pool = "Standard" }), nil)
		expect.equal(ResumeData.recruit({ count = 1, banner = "Free", pool = "Standard" }), nil)
		expect.equal(ResumeData.recruit({ count = 1, banner = "Gold", pool = {} }), nil)
	end)

	-- The teleport data.
	t.test("teleport data reads back as it was packed", function()
		local resume = {
			at = 5000,
			story = { key = SECOND, difficulty = "Normal", auto = "Next" },
			recruit = { count = 50, banner = "Standard", pool = "Standard" },
		}
		expect.deepEqual(ResumeData.read(ResumeData.pack(resume), 5020), resume)
		local world = { at = 5000, world = true }
		expect.deepEqual(ResumeData.read(ResumeData.pack(world), 5020), world)
	end)
	t.test("old, foreign and broken teleport data is ignored", function()
		local packed = ResumeData.pack({ at = 5000 })
		expect.equal(ResumeData.read(packed, 5000 + IdleConfig.RESUME_WITHIN + 1), nil)
		expect.equal(ResumeData.read(nil, 5000), nil)
		expect.equal(ResumeData.read({ other = true }, 5000), nil)
		expect.equal(ResumeData.read({ idleRejoin = { at = 0 / 0 } }, 5000), nil)
		local odd = ResumeData.read({ idleRejoin = { at = 5000, story = { key = 1 }, raid = "x" } }, 5000)
		expect.deepEqual(odd, { at = 5000 })
	end)

	-- The save, for a player who left by themselves.
	t.test("a save's fight reads back as it was kept", function()
		local story = { story = { key = SECOND, difficulty = "Hard", auto = "Repeat" } }
		expect.deepEqual(ResumeData.point(story), story)
		local raids = { raid = { id = Raids.BOSSES[1].id, difficulty = "Nightmare", squad = { "A", "B" } } }
		expect.deepEqual(ResumeData.point(raids), raids)
		expect.deepEqual(ResumeData.point({ world = true }), { world = true })
	end)
	t.test("a save with nothing to go on with, or a broken one, is Infinite", function()
		expect.deepEqual(ResumeData.point(Progress.template().resume), {})
		expect.deepEqual(ResumeData.point("Raid"), {})
		expect.deepEqual(ResumeData.point({ story = { key = FIRST, auto = "Off" }, raid = { id = 1 }, world = 1 }), {})
	end)
	t.test("Story's AUTO is only ever NEXT or REPEAT", function()
		expect.equal(ResumeData.readAuto("Next"), "Next")
		expect.equal(ResumeData.readAuto("Repeat"), "Repeat")
		expect.equal(ResumeData.readAuto("Off"), nil)
		expect.equal(ResumeData.readAuto({ "Next" }), nil)
	end)
end
