--!strict
-- Same-server lobbies. Only the server supplies identities, profiles and the clock.
-- Calls here (including the adapter) never yield. One heartbeat advances each party once.
local Features = game:GetService("ReplicatedStorage").Features
local Config = require(Features.Raids.RaidsConfig)
local Rules = require(Features.Raids.RaidsRules)
local Definitions = require(Features.Raids.RaidsDefinitions)
local BattleConfig = require(Features.Battle.BattleConfig)
local Passes = require(Features.Shop.Passes)
local Types = require(Features.Battle.BattleTypes)
local Data = require(Features.PlayerData.PlayerDataTypes)
local Progress = require(script.Parent.Parent.PlayerData.Progress)
local Rewards = require(script.Parent.RaidsProgress)
local Sim = require(script.Parent.Parent.Battle.BattleSim)
local InfinitySpend = require(script.Parent.Parent.Shop.InfinitySpend)

type Save = Data.SaveData
type Adapter = {
	get: (number) -> Save?,
	available: (number) -> boolean,
	admin: (number) -> boolean,
	name: (number) -> string,
	send: (number, string, ...any) -> (),
	restore: (number) -> (),
	changed: (number) -> (),
	ultimate: (number) -> (),
	force: (number) -> string?,
	-- A member's raid started (each AUTO RAID one too), and ran to its end, won or not.
	began: (number, boss: string, difficulty: string) -> (),
	ended: (number, boolean) -> (),
	-- A member's win dropped the event boss's hero: the whole server hears about it.
	heroDropped: (number, string, string) -> (),
	-- Seconds a raid stands still at most for the members' pictures to load (none if nil).
	hold: number?,
}

type Fight = {
	battle: Sim.Battle,
	speed: number,
	owed: number,
	repeated: boolean,
	names: { [number]: string },
	results: { [number]: Rewards.Result },
	remaining: number?,
	interrupted: boolean,
	-- Members who chose GIVE UP on the REVIVE offer now open (cleared by each new offer).
	declined: { [number]: boolean },
	-- The seconds left to wait for the members whose pictures are still loading.
	hold: number?,
	loading: { [number]: boolean },
}
type Lobby = {
	id: number,
	boss: Definitions.Boss,
	tier: number,
	admin: boolean,
	members: { number }, -- join order, leader first
	slots: { [number]: Rules.PartySlot },
	ready: { [number]: boolean },
	petOwner: number?,
	petKey: number?,
	bots: { [number]: Save },
	rematch: boolean?,
	fight: Fight?,
}

local Party = {}

local function integer(x: any): boolean
	return typeof(x) == "number" and x % 1 == 0
end

local function resetReady(p: Lobby)
	table.clear(p.ready)
	for id in p.bots do
		p.ready[id] = true
	end
end

local function phase(p: Lobby): string
	local fight = p.fight
	return if not fight then "Lobby" elseif next(fight.results) then "Result" else "Fighting"
end

function Party.new(api: Adapter)
	local lobbies: { [number]: Lobby } = {}
	local membership: { [number]: Lobby } = {}
	local serial = 0
	local rng = Random.new()
	local manager = {}

	local function save(p: Lobby, id: number): Save
		return p.bots[id] or assert(api.get(id), "Party member lost their save")
	end

	local function send(p: Lobby, id: number, key: string, ...: any)
		if not p.bots[id] then
			api.send(id, key, ...)
		end
	end

	local function broadcast(p: Lobby, key: string, ...: any)
		for _, id in p.members do
			send(p, id, key, ...)
		end
	end

	-- Public fields only. Remote arrays must stay dense even with an empty front slot.
	local function view(p: Lobby)
		local members, slots = {}, {}
		for _, id in p.members do
			local data = p.bots[id] or api.get(id)
			if not data then
				continue
			end
			table.insert(members, {
				userId = id,
				name = if p.bots[id] then "Stand-in" else api.name(id),
				ready = p.ready[id] == true,
				auto = data.settings.auto,
				pet = Progress.battlePet(data),
			})
		end
		for index = 1, Config.TEAM_SIZE do
			local slot = p.slots[index]
			if slot then
				local data = p.bots[slot.ownerId] or api.get(slot.ownerId)
				local hero = if data then data.heroes[slot.heroId] else nil
				local current = if p.fight then p.fight.battle.team[index] else hero
				if current then
					table.insert(slots, {
						slot = index,
						ownerId = slot.ownerId,
						heroId = slot.heroId,
						level = current.level,
						ascended = current.ascended,
						skin = current.skin,
					})
				end
			end
		end
		local leader = p.members[1]
		local leaderSave = api.get(leader)
		return {
			id = p.id,
			leader = leader,
			boss = p.boss.id,
			difficulty = Rules.tierName(p.tier),
			members = members,
			slots = slots,
			free = Config.TEAM_SIZE - #slots,
			petOwner = p.petOwner,
			autoRaid = leaderSave ~= nil and leaderSave.raids.auto,
			rematch = p.rematch,
			phase = phase(p),
			remaining = if p.fight then p.fight.remaining else nil,
		}
	end

	local function update(p: Lobby)
		broadcast(p, "RaidParty", view(p))
	end

	-- The boss and difficulty a leader asks for, or why a party can't fight them. SUPER LUCK is solo only.
	local function target(data: Save, id: unknown, name: unknown): (Definitions.Boss?, number, string)
		local boss = if typeof(id) == "string" then Definitions.byId[id] else nil
		local tier = Rules.difficultyIndex(name)
		if not boss or not tier then
			return nil, 0, "NO SUCH RAID"
		elseif tier == Config.LUCK.INDEX then
			return nil, 0, "SUPER LUCK IS SOLO ONLY"
		end
		local open, why = Rules.open(data.raids, boss.id, tier)
		if not open then
			return nil, 0, why
		end
		return boss, tier, ""
	end

	local function snapshot(p: Lobby, id: number, f: Fight)
		local snap = Sim.snapshot(f.battle)
		snap.partyId = p.id
		for _, fighter in snap.fighters do
			if fighter.ownerId then
				fighter.ownerName = f.names[fighter.ownerId]
				local hero = f.battle.team[fighter.slot]
				fighter.ownerGrade = hero.grade
				fighter.ownerEmblem = hero.ownerEmblem
			end
		end
		send(p, id, "Snapshot", snap, f.speed, Sim.autoFor(f.battle, id), false)
	end

	local function canJoin(p: Lobby, id: number): boolean
		return not p.fight
			and p.admin == api.admin(id)
			and not next(p.bots)
			and #p.members < Config.PARTY_SIZE
			and Rules.room(p.members, p.slots, true)
	end

	local function stop(p: Lobby, f: Fight, reason: string)
		f.remaining = nil
		f.interrupted = true
		broadcast(p, "AutoRaidStopped", reason)
	end

	function manager.active(id: number): boolean
		local p = membership[id]
		return p ~= nil and p.fight ~= nil
	end

	-- A member's pictures are in: the raid starts once everyone's are.
	function manager.loaded(id: number)
		local p = membership[id]
		if p and p.fight then
			p.fight.loading[id] = nil
		end
	end

	-- In the raid itself, not on its result.
	function manager.fighting(id: number): boolean
		local p = membership[id]
		return p ~= nil and phase(p) == "Fighting"
	end

	function manager.contains(id: number): boolean
		return membership[id] ~= nil
	end

	-- Equipped pets may change outside the lobby. A running raid keeps its original loadout.
	function manager.refresh(id: number)
		local p = membership[id]
		if not p or p.fight then
			return
		end
		local data = api.get(id)
		if p.petOwner == id and (not data or data.equippedPet ~= p.petKey) then
			p.petOwner, p.petKey = nil, nil
		end
		resetReady(p)
		update(p)
	end

	function manager.leave(id: number, restore: boolean)
		local p = membership[id]
		if not p then
			return
		end
		membership[id] = nil
		p.rematch = nil
		local index = assert(table.find(p.members, id), "Missing party member")
		table.remove(p.members, index)
		for i, slot in p.slots do
			if slot.ownerId == id then
				p.slots[i] = nil
			end
		end
		if p.petOwner == id then
			p.petOwner, p.petKey = nil, nil
		end
		resetReady(p)
		local f = p.fight
		if f then
			-- Frozen fighters and pet stay. Only current members receive results and rewards.
			local owners = assert(f.battle.ownerAuto, "Missing party controls")
			owners[id] = true
			f.interrupted = true
			if f.remaining then
				stop(p, f, "A MEMBER LEFT")
			end
		end
		if #p.members == 0 or p.bots[p.members[1]] then
			lobbies[p.id] = nil
		else
			update(p)
		end
		api.send(id, "RaidParty", false)
		if restore and f then
			api.restore(id)
		end
	end

	local function begin(p: Lobby, team: { Types.TeamMember }, pet: Types.BattlePet?, repeated: boolean)
		local battle = Sim.new(team, Random.new(), 1, true, pet, Rules.plan(p.boss, p.tier))
		battle.revivable = true
		local owners: { [number]: boolean } = {}
		local names: { [number]: string } = {}
		for _, id in p.members do
			owners[id] = save(p, id).settings.auto
			names[id] = if p.bots[id] then "Stand-in" else api.name(id)
		end
		battle.ownerAuto = owners
		local speed = save(p, p.members[1]).settings.speed
		local f: Fight = {
			battle = battle,
			owed = 0,
			speed = if table.find(BattleConfig.SPEEDS, speed) then speed else 1,
			repeated = repeated,
			results = {},
			names = names,
			interrupted = false,
			declined = {},
			hold = api.hold,
			loading = {},
		}
		p.rematch = nil
		p.fight = f
		update(p)
		for _, id in p.members do
			if not p.bots[id] then
				f.loading[id] = true
				snapshot(p, id, f)
				api.began(id, p.boss.name, Rules.tierName(p.tier))
			end
		end
	end

	local function start(p: Lobby): (boolean, string)
		if #p.members < 2 then
			return false, "WAIT FOR A MEMBER"
		end
		local open, why = Rules.open(save(p, p.members[1]).raids, p.boss.id, p.tier)
		if not open then
			return false, why
		end
		local pet: Types.BattlePet? = nil
		local offered = false
		for _, id in p.members do
			if not p.ready[id] then
				return false, "EVERYONE MUST BE READY"
			end
			if not p.bots[id] and (not api.get(id) or not api.available(id) or api.admin(id) ~= p.admin) then
				return false, "MEMBER BUSY"
			end
			local data = save(p, id)
			if p.rematch and Rewards.bagFull(data) then
				return false, "A MEMBER'S GEAR BAG IS FULL"
			end
			local equipped = Progress.battlePet(data)
			if equipped then
				offered = true
			end
			if id == p.petOwner then
				if not equipped or data.equippedPet ~= p.petKey then
					return false, "PICK THE PET AGAIN"
				end
				pet = equipped
			end
		end
		if offered and not pet then
			return false, "PICK A PET"
		end
		local team: { Types.TeamMember } = {}
		for i = 1, Config.TEAM_SIZE do
			local slot = p.slots[i]
			if not slot then
				return false, "FILL ALL FOUR SLOTS"
			end
			local hero = Progress.battleMember(save(p, slot.ownerId), slot.heroId, i)
			if not hero then
				return false, "HERO UNAVAILABLE"
			end
			hero.ownerId = slot.ownerId
			hero.ownerEmblem = save(p, slot.ownerId).emblems[slot.heroId]
			table.insert(team, hero)
		end
		begin(p, team, pet, false)
		return true, ""
	end

	local function repeatAllowed(p: Lobby, f: Fight): boolean
		if f.interrupted or not save(p, p.members[1]).raids.auto then
			return false
		end
		-- A limited event can end between two fights.
		local open, why = Rules.open(save(p, p.members[1]).raids, p.boss.id, p.tier)
		if not open then
			stop(p, f, why)
			return false
		end
		for _, id in p.members do
			if Rewards.bagFull(save(p, id)) then
				stop(p, f, "A MEMBER'S GEAR BAG IS FULL")
				return false
			end
		end
		return true
	end

	local function finish(p: Lobby, f: Fight, won: boolean, seconds: number, falls: number)
		if next(f.results) then
			return
		end
		for _, id in p.members do
			local spec: Rewards.Run =
				{ boss = p.boss, difficulty = p.tier, squad = {}, settled = false, repeated = f.repeated }
			if won and not p.bots[id] then
				spec.forced = api.force(id)
			end
			local result = assert(
				Rewards.finish(
					save(p, id),
					spec,
					won,
					seconds,
					falls,
					rng,
					if f.battle.raid then f.battle.raid.boss else nil
				),
				"Raid already paid"
			)
			f.results[id] = result
			if not p.bots[id] then
				api.changed(id)
				api.send(id, "RaidResult", result)
				api.ended(id, won)
				if result.hero then
					api.heroDropped(id, result.hero, p.boss.id)
				end
			end
		end
		if f.interrupted then
			stop(p, f, "A MEMBER LEFT")
		elseif won and repeatAllowed(p, f) then
			f.remaining = Config.PARTY_COUNTDOWN
			broadcast(p, "RaidAgain", f.remaining)
		end
		update(p)
	end

	function manager.step(dt: number)
		-- A session can close just before PlayerRemoving (the profile opened elsewhere).
		for id in membership do
			if not api.get(id) then
				manager.leave(id, false)
			end
		end
		for _, p in lobbies do
			local f = p.fight
			if not f then
				continue
			end
			if f.remaining then
				f.remaining -= dt
				if f.remaining <= 0 then
					f.remaining = nil
					if repeatAllowed(p, f) then
						begin(p, f.battle.team, f.battle.petChoice, true)
					else
						update(p)
					end
				end
			elseif f.hold then
				f.hold -= dt
				local waiting = false
				for id in f.loading do
					waiting = waiting or membership[id] == p
				end
				if not waiting or f.hold <= 0 then
					f.hold = nil
				end
			elseif not next(f.results) then
				local events, interval = Sim.advance(f, dt)
				if #events > 0 then
					broadcast(p, "Events", events, interval)
				end
				for _, event in events do
					if event.kind == "StageOver" then
						finish(p, f, event.won, event.seconds, event.falls)
						break
					elseif event.kind == "ReviveOffer" then
						f.declined = {}
					elseif event.kind == "Ultimate" then
						for _, fighter in f.battle.fighters do
							local owner = fighter.ownerId
							if fighter.id == event.id and owner and membership[owner] == p then
								api.ultimate(owner)
								break
							end
						end
					end
				end
			end
		end
	end

	function manager.request(id: number, verb: unknown, a: any, b: any): (boolean, string)
		local data = api.get(id)
		if not data then
			return false, "SAVE NOT READY"
		end
		local p = membership[id]
		if verb == "List" then
			local list = {}
			for _, other in lobbies do
				if canJoin(other, id) then
					table.insert(list, view(other))
				end
			end
			api.send(id, "RaidParties", list)
			return true, ""
		elseif verb == "State" then
			api.send(id, "RaidParty", if p then view(p) else false)
			return true, ""
		elseif verb == "Create" or verb == "Join" then
			if p or not api.available(id) then
				return false, "LEAVE YOUR CURRENT RAID OR STAGE FIRST"
			end
			if verb == "Join" then
				local other = if integer(a) then lobbies[a] else nil
				if not other or not canJoin(other, id) then
					return false, "PARTY UNAVAILABLE"
				end
				membership[id] = other
				table.insert(other.members, id)
				resetReady(other)
				update(other)
			else
				local boss, tier, why = target(data, a, b)
				if not boss then
					return false, why
				end
				serial += 1
				local created: Lobby = {
					id = serial,
					boss = boss,
					tier = tier,
					admin = api.admin(id),
					members = { id },
					slots = {},
					ready = {},
					bots = {},
				}
				lobbies[serial] = created
				membership[id] = created
				update(created)
			end
			return true, ""
		end
		if not p then
			return false, "NO PARTY"
		end
		local leader = p.members[1] == id
		if verb == "Leave" then
			manager.leave(id, true)
			return true, ""
		elseif (verb == "Lobby" or verb == "Rematch") and leader and phase(p) == "Result" then
			if verb == "Rematch" then
				if #p.members < 2 then
					return false, "RETURN TO LOBBY AND INVITE A MEMBER"
				end
				for _, uid in p.members do
					if Rewards.bagFull(save(p, uid)) then
						return false, "A MEMBER'S GEAR BAG IS FULL"
					end
				end
			end
			p.rematch = verb == "Rematch"
			p.fight = nil
			resetReady(p)
			if p.rematch then
				p.ready[id] = true
			end
			update(p)
			for _, uid in p.members do
				if not p.bots[uid] then
					api.restore(uid)
				end
			end
			return true, ""
		elseif p.fight then
			return false, "RAID ALREADY STARTED"
		end

		if verb == "Place" or verb == "Remove" then
			if not integer(a) or a < 1 or a > Config.TEAM_SIZE then
				return false, "NO SUCH SLOT"
			end
			local old = p.slots[a]
			if old and old.ownerId ~= id then
				return false, "ANOTHER PLAYER'S SLOT"
			end
			if verb == "Remove" then
				if not old then
					return false, "EMPTY SLOT"
				end
				p.slots[a] = nil
			else
				if typeof(b) ~= "string" or not Progress.battleMember(data, b, a) then
					return false, "PICK ONE OF YOUR HEROES"
				end
				for _, slot in p.slots do
					if slot.ownerId == id and slot.heroId == b then
						return false, "ALREADY PLACED"
					end
				end
				p.slots[a] = { ownerId = id, heroId = b }
				-- Keep a second seat open until the first guest joins.
				if not Rules.room(p.members, p.slots, #p.members == 1) then
					p.slots[a] = old
					return false, "LEAVE A SLOT FOR EACH MEMBER"
				end
			end
		elseif verb == "Ready" and typeof(a) == "boolean" then
			p.ready[id] = a
			update(p)
			return true, ""
		elseif not leader then
			return false, "LEADER ONLY"
		elseif verb == "Invite" then
			if not integer(a) or math.abs(a) > 2 ^ 53 or membership[a] or not api.get(a) or not canJoin(p, a) then
				return false, "PLAYER UNAVAILABLE"
			end
			if not api.available(a) then
				return false, "PLAYER IN A STAGE"
			end
			api.send(a, "RaidInvite", view(p))
			api.send(id, "RaidInviteSent", api.name(a))
			return true, ""
		elseif verb == "Configure" then
			local boss, tier, why = target(data, a, b)
			if not boss then
				return false, why
			end
			p.boss, p.tier = boss, tier
		elseif verb == "Pet" then
			if not integer(a) or not table.find(p.members, a) then
				return false, "NO SUCH MEMBER"
			end
			local owner = p.bots[a] or api.get(a)
			if not owner or not Progress.battlePet(owner) then
				return false, "NO PET EQUIPPED"
			end
			p.petOwner, p.petKey = a, owner.equippedPet
		elseif verb == "Start" then
			return start(p)
		else
			return false, "UNKNOWN PARTY REQUEST"
		end
		p.rematch = nil
		resetReady(p)
		update(p)
		return true, ""
	end

	-- Called instead of the personal battle controls while the party has the screen.
	function manager.input(id: number, action: unknown, value: any, extra: any): (boolean, string)
		local p = membership[id]
		if not p then
			return false, "NO PARTY"
		end
		local f = p.fight
		local leader = p.members[1] == id
		local data = api.get(id)
		if not data then
			return false, "SAVE NOT READY"
		end
		if action == "SetAutoRaid" and leader and typeof(value) == "boolean" then
			data.raids.auto = value
			api.changed(id)
			broadcast(p, "AutoRaid", value)
			if not value and f and f.remaining then
				stop(p, f, "AUTO RAID OFF")
			end
			update(p)
		elseif not f then
			return false, "NO PARTY RAID"
		elseif action == "LeaveStage" then
			manager.leave(id, true)
		elseif action == "Ready" then
			api.send(id, "RaidParty", view(p))
			snapshot(p, id, f)
			if f.results[id] then
				api.send(id, "RaidResult", f.results[id])
			end
			if f.remaining then
				api.send(id, "RaidAgain", f.remaining)
			end
		elseif action == "SetAuto" and typeof(value) == "boolean" then
			data.settings.auto = value
			local owners = assert(f.battle.ownerAuto, "Missing party controls")
			owners[id] = value
			api.send(id, "Auto", value)
			update(p)
		elseif
			action == "SetSpeed"
			and leader
			and typeof(value) == "number"
			and table.find(BattleConfig.SPEEDS, value)
		then
			-- 3x needs the leader's 3X SPEED pass: without it the button wraps round to 1x.
			local speed = if Passes.speedAllowed(data, value) then value else BattleConfig.SPEEDS[1]
			if speed ~= value then
				api.send(id, "SpeedLocked", value)
			end
			data.settings.speed = speed
			f.speed = speed
			broadcast(p, "Speed", speed)
		elseif action == "SetPaused" then
			api.send(id, "Paused", false)
		elseif action == "Revive" then
			-- REVIVE (docs/MONETIZATION.md): any member can pay from their own Infinity Gems, and the
			-- whole team gets back up.
			local cost = Sim.reviveCost(f.battle)
			if cost == nil or not Sim.reviveOffered(f.battle) then
				return false, "NO REVIVE RIGHT NOW"
			elseif not InfinitySpend.spend(data, cost, "Revive", "Party raid " .. p.boss.id) then
				return false, "NOT ENOUGH INFINITY GEMS"
			end
			Sim.revive(f.battle)
			api.changed(id)
			broadcast(p, "RevivePaid", api.name(id))
		elseif action == "GiveUp" then
			-- The offer ends early only once every player in the party has given up on it.
			f.declined[id] = true
			for _, member in p.members do
				if not p.bots[member] and not f.declined[member] then
					return true, ""
				end
			end
			Sim.declineRevive(f.battle)
		elseif action == "Ultimate" and integer(value) and Sim.requestUltimate(f.battle, value, id) then
			return true, ""
		elseif
			action == "Ability"
			and integer(value)
			and typeof(extra) == "string"
			and Sim.requestAbility(f.battle, value, extra, id)
		then
			return true, ""
		else
			return false, "CONTROL UNAVAILABLE"
		end
		return true, ""
	end

	-- Admin tools never place a test save alongside a regular player.
	function manager.fill(id: number): (boolean, string)
		local p = membership[id]
		if not p or not p.admin or p.fight or #p.members ~= 1 or next(p.slots) then
			return false, "CREATE AN EMPTY ADMIN PARTY FIRST"
		end
		local picks = { "Mpaku", "ArrowHero", "AgentHero", "NicholasFurios" }
		for i, hero in picks do
			local uid = id
			if i > 1 then
				uid = -1000000000 - i
				local bot = Progress.template()
				Progress.maxEverything(bot)
				bot.gear = {} -- Stand-ins start with room for drops.
				bot.settings.auto = true
				p.bots[uid] = bot
				table.insert(p.members, uid)
			end
			p.slots[i] = { ownerId = uid, heroId = hero }
			if not p.petOwner and Progress.battlePet(save(p, uid)) then
				p.petOwner, p.petKey = uid, save(p, uid).equippedPet
			end
		end
		resetReady(p)
		update(p)
		return true, "PARTY FILLED"
	end

	function manager.win(id: number): (boolean, string)
		local p = membership[id]
		if p and p.admin and next(p.bots) and p.fight and Sim.clearEnemies(p.fight.battle) then
			return true, "PARTY RAID WON"
		end
		return false, "USE A FILLED TEST PARTY DURING COMBAT"
	end

	return manager
end

return Party
