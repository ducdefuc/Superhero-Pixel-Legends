-- The Emperor God skin (docs/EMPEROR_GOD.md, batch EG2). Run on a Studio playtest's Server.
-- Checks that it makes Dr Demise exactly 25% stronger on top of everything else and changes nothing
-- else, that only an owned skin goes on the right hero, that old and broken saves load, and that the
-- battle, the power numbers, the player cards and the leaderboards all know he wears it.
-- The screens are checked in the Client by hand: see "The skin" in the doc.
local replicated = game:GetService("ReplicatedStorage")
local server = game:GetService("ServerScriptService").Server
if replicated.Features:FindFirstChild("Skins") == nil then
	return "FAILED: there are no skins in the game"
end
local SkinDefinitions = require(replicated.Features.Skins.SkinDefinitions)
local Skins = require(replicated.Features.Skins.Skins)
local HeroArt = require(replicated.Features.Sprites.HeroArt)
local SpriteSheets = require(replicated.Features.Sprites.SpriteSheets)
local HeroDefinitions = require(replicated.Features.Heroes.HeroDefinitions)
local HeroStats = require(replicated.Features.Heroes.HeroStats)
local EmblemStats = require(replicated.Features.Emblems.EmblemStats)
local LeaderboardRules = require(replicated.Features.Leaderboard.LeaderboardRules)
local LeaderboardProgress = require(server.Leaderboard.LeaderboardProgress)
local PlayersService = require(server.Players.PlayersService)
local Progress = require(server.PlayerData.Progress)
local Summoning = require(server.Summon.Summoning)
local BattleSim = require(server.Battle.BattleSim)

local HERO, SKIN, OTHER = "DrDemice", "EmperorGod", "ThunderHero"
local BONUS = 0.25
local POWER = (1 + BONUS) ^ HeroStats.POWER_CURVE

local checks, problems = 0, {}
local function check(passed, what)
	checks += 1
	if not passed then
		table.insert(problems, what)
	end
end
-- `with` is `share` times `without`, give or take the game's own rounding of both.
local function times(with, without, share, step, what)
	check(math.abs(with - without * share) <= step * (1 + share) / 2 + 1e-6, `{what}: {with} from {without}`)
end
local function ratio(with, without, share, what)
	check(math.abs(with / without / share - 1) < 0.002, `{what}: x{with / without}, not x{share}`)
end
local function same(a, b)
	if typeof(a) ~= "table" or typeof(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
local function copy(value)
	if typeof(value) ~= "table" then
		return value
	end
	local out = {}
	for key, inner in value do
		out[key] = copy(inner)
	end
	return out
end

-- 1. The skin and its art: every pose and piece Dr Demise has, so no scene misses one.
local skin = SkinDefinitions[SKIN]
check(skin ~= nil and skin.hero == HERO, "the skin isn't Dr Demise's")
check(skin.name == "Emperor God", `the skin is called {skin.name}`)
check(skin.bonus == BONUS, `the skin gives {skin.bonus}`)
local base, art = SpriteSheets.heroes[HERO], SpriteSheets.heroes[SKIN]
for _, field in { "card", "icon", "effect", "hitEffect" } do
	check(art[field] ~= nil, `the skin's sheet has no {field}`)
end
for name in base.ultimateEffects do
	local piece = art.ultimateEffects[name]
	check(piece ~= nil and piece.image ~= "", `the skin's sheet has no {name}`)
end
for id, definition in SkinDefinitions do
	check(HeroDefinitions[definition.hero] ~= nil, `{id}'s hero isn't in the game`)
	check(SpriteSheets.heroes[definition.art] ~= nil, `{id} has no sheet`)
	check(HeroDefinitions[id] == nil, `{id} is also a hero's id`)
end

-- 2. Which art shows: the skin's only on its own hero.
check(HeroArt.id(HERO, false, SKIN) == SKIN, "Dr Demise in the skin shows other art")
check(HeroArt.of(HERO, nil, SKIN) == art, "Dr Demise in the skin shows another sheet")
check(HeroArt.id(HERO) == HERO and HeroArt.id(HERO, false, nil) == HERO, "Dr Demise without it shows other art")
check(HeroArt.id(HERO, false, "Nope") == HERO, "a skin that isn't in the game changes his art")
check(HeroArt.id(OTHER, false, SKIN) == OTHER, "another hero shows the skin")
check(HeroArt.id(OTHER, true, SKIN) == HeroArt.id(OTHER, true), "another hero loses its ascended art to the skin")

-- 3. Exactly 25% on HP and attack, last, whatever else he has, and nothing else moves.
local function bonusOf(stats, worn)
	local bonus: any = HeroStats.addBonuses(stats)
	bonus.skin = if worn then BONUS else 0
	return bonus
end
local BUILDS = {
	{ name = "nothing", stats = {} },
	{
		name = "good gear",
		stats = { attack = 0.8, maxHp = 1.2, critChance = 0.1, energyGain = 0.2, special = 0.3, abilities = 2 },
	},
	{
		name = "every cap passed",
		stats = {
			attack = 3,
			maxHp = 4,
			attackSpeed = 9,
			critChance = 9,
			critDamage = 9,
			energyGain = 9,
			special = 2,
			lifesteal = 9,
			damageReduction = 9,
			dodge = 9,
			abilities = 6,
		},
	},
}
for _, build in BUILDS do
	for _, level in { 1, 37, HeroStats.MAX_LEVEL } do
		for _, grade in { 0, 5 } do
			local name = `{build.name}, level {level}, +{grade}`
			local plain = HeroStats.sheet(HERO, level, grade, bonusOf(build.stats, false))
			local worn = HeroStats.sheet(HERO, level, grade, bonusOf(build.stats, true))
			times(worn.maxHp, plain.maxHp, 1 + BONUS, 1, `HP with {name}`)
			times(worn.attack, plain.attack, 1 + BONUS, 0.1, `attack with {name}`)
			for field, value in plain do
				if not table.find({ "maxHp", "attack", "hpBonus", "attackBonus" }, field) then
					check(same(worn[field], value), `{field} changed with {name}`)
				end
			end
			ratio(
				HeroStats.strength(HERO, level, grade, bonusOf(build.stats, true)),
				HeroStats.strength(HERO, level, grade, bonusOf(build.stats, false)),
				1 + BONUS,
				`strength with {name}`
			)
			ratio(
				HeroStats.power(HERO, level, grade, bonusOf(build.stats, true)),
				HeroStats.power(HERO, level, grade, bonusOf(build.stats, false)),
				POWER,
				`power with {name}`
			)
		end
	end
end

-- 4. Putting it on: only an owned skin, on its own hero, that the player has.
local fresh = Progress.template()
check(next(fresh.skins) == nil, "a new player owns a skin")
check(not Progress.wearSkin(fresh, HERO, SKIN), "someone without Dr Demise put it on")
fresh.skins[SKIN] = true
check(not Progress.wearSkin(fresh, HERO, SKIN), "an owner without Dr Demise put it on")
fresh.skins[SKIN] = nil
fresh.heroes[HERO] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
fresh.heroes[OTHER] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
check(not Progress.wearSkin(fresh, HERO, SKIN), "it went on without being owned")
fresh.skins[SKIN] = true
check(not Progress.wearSkin(fresh, OTHER, SKIN), "it went on another hero")
check(fresh.heroes[OTHER].skin == nil, "another hero kept it")
for _, bad in { "Nope", "DrDemice", 5, true, {}, 0 / 0 } do
	check(not Progress.wearSkin(fresh, HERO, bad), `"{tostring(bad)}" went on`)
	check(bad == HERO or not Progress.wearSkin(fresh, bad, SKIN), `it went on "{tostring(bad)}"`)
end
check(not Progress.wearSkin(fresh, HERO, ""), "taking off nothing counted as a change")
check(Progress.wearSkin(fresh, HERO, SKIN) and fresh.heroes[HERO].skin == SKIN, "it didn't go on")
check(not Progress.wearSkin(fresh, HERO, SKIN), "putting it on twice counted as a change")
check(Progress.view(fresh).skins[SKIN] == true, "the client isn't told it's owned")
check(Progress.view(fresh).heroes[HERO].skin == SKIN, "the client isn't told it's worn")
check(Progress.wearSkin(fresh, HERO, "") and fresh.heroes[HERO].skin == nil, "it didn't come off")
check(fresh.skins[SKIN] == true, "taking it off lost it")

-- 5. The sealed copy: a BAG item, used once on a hero who's there, as many copies as they like.
do
	local bagItem
	for _, item in require(replicated.Features.Bag.BagItems) do
		if item.skinId == SKIN then
			bagItem = item
		end
	end
	check(bagItem ~= nil and bagItem.tab == "Heroes" and bagItem.tradeable, "it isn't a tradeable item under HEROES")
	check(bagItem ~= nil and bagItem.rarity == "Divine" and bagItem.name == "Emperor God Skin", "its name or rarity")
	local sealed = Progress.template()
	check(not Progress.useSkinItem(sealed, SKIN), "it was used without a copy")
	check(not pcall(Progress.giveSkinItem, sealed, "Nope"), "a skin that isn't in the game went into the BAG")
	Progress.giveSkinItem(sealed, SKIN)
	Progress.giveSkinItem(sealed, SKIN)
	check(sealed.skinItems[SKIN] == 2 and next(sealed.skins) == nil, "two copies aren't in the BAG, unused")
	check(bagItem.count(Progress.view(sealed)) == 2, "the BAG doesn't show two")
	check(not Progress.useSkinItem(sealed, SKIN), "it was used without Dr Demise")
	check(sealed.skinItems[SKIN] == 2 and sealed.skins[SKIN] == nil, "refusing it took a copy")
	sealed.heroes[HERO] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
	for _, bad in { "Nope", "DrDemice", 5, true, {}, 0 / 0 } do
		check(not Progress.useSkinItem(sealed, bad), `"{tostring(bad)}" was used`)
	end
	check(not Progress.useSkinItem(sealed, nil), "nothing was used")
	check(sealed.heroes[HERO].skin == nil and not Progress.wearSkin(sealed, HERO, SKIN), "a sealed skin can be worn")
	check(Progress.useSkinItem(sealed, SKIN), "it can't be used")
	check(sealed.skins[SKIN] == true and sealed.heroes[HERO].skin == SKIN, "using it didn't put it on him")
	check(sealed.skinItems[SKIN] == 1, "using it didn't take one copy")
	check(not Progress.useSkinItem(sealed, SKIN), "a second copy was used up for nothing")
	check(sealed.skinItems[SKIN] == 1, "the second copy is gone")
	-- Loading keeps them, one this version doesn't know too, and drops junk.
	local loaded: any = sealed
	loaded.skinItems.FutureSkin = 3
	loaded.skinItems.Zero, loaded.skinItems.Less, loaded.skinItems.Text = 0, -2, "x"
	loaded.skinItems.Nan, loaded.skinItems.Endless, loaded.skinItems[7], loaded.skinItems.Part =
		0 / 0, math.huge, 2, 2.9
	Progress.normalize(loaded)
	local kept = loaded.skinItems
	check(kept[SKIN] == 1 and kept.FutureSkin == 3 and kept.Part == 2, "copies are gone after loading")
	check(kept.Zero == nil and kept.Less == nil and kept.Text == nil, "junk copies load")
	check(kept.Nan == nil and kept.Endless == nil and kept[7] == nil, "junk copies load")
	for _, junk in { 5, "x", true } do
		local broken: any = Progress.template()
		broken.skinItems = junk
		check(pcall(Progress.normalize, broken) and next(broken.skinItems) == nil, `a save with {junk} for copies`)
	end
	local old: any = Progress.template()
	old.skinItems = nil
	old.skins = { [SKIN] = true }
	check(pcall(Progress.normalize, old), "a save from before sealed skins doesn't load")
	check(next(old.skinItems) == nil and old.skins[SKIN] == true, "who owned it before doesn't keep it as it was")
end

-- And owned: once, and on him at once, or when he's recruited.
local buyer = Progress.template()
check(not Progress.giveSkin(buyer, "Nope") and next(buyer.skins) == nil, "a skin that isn't in the game was given")
check(Progress.giveSkin(buyer, SKIN) and buyer.skins[SKIN] == true, "it wasn't given")
check(not Progress.giveSkin(buyer, SKIN), "it was given twice")
buyer.heroItems[HERO] = { earned = 2 }
local got = Summoning.useHeroItem(buyer, HERO, -1)
check(got ~= nil and got.outcome == "New", "Dr Demise wasn't recruited")
check(buyer.heroes[HERO].skin == SKIN, "he didn't arrive in the skin that was waiting")
Progress.wearSkin(buyer, HERO, "")
Summoning.useHeroItem(buyer, HERO, 0)
check(buyer.heroes[HERO].grade == 1 and buyer.heroes[HERO].skin == nil, "a grade put the skin back on")
local owner = Progress.template()
owner.heroes[HERO] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0 }
Progress.giveSkin(owner, SKIN)
check(owner.heroes[HERO].skin == SKIN, "it isn't on him when he's owned already")
local unowned = Progress.template()
unowned.heroItems[HERO] = { earned = 1 }
Summoning.useHeroItem(unowned, HERO, -1)
check(unowned.heroes[HERO].skin == nil, "he arrived in a skin nobody owns")

-- 6. Saves: from before skins, broken ones, and one with a skin this version doesn't know.
local function loads(skins, worn)
	local data: any = Progress.template()
	data.heroes[HERO] = { level = 9, xp = 0, grade = 1, bondLevel = 1, bondXp = 0, skin = worn }
	data.heroes[OTHER] = { level = 9, xp = 0, grade = 1, bondLevel = 1, bondXp = 0, skin = worn }
	data.skins = skins
	local fine, problem = pcall(Progress.normalize, data)
	check(fine, `a save with skins {tostring(skins)} doesn't load: {problem}`)
	check(typeof(data.skins) == "table", "a save has no skins table")
	check(data.heroes[OTHER].skin == nil, "another hero loads with the skin")
	return data
end
check(loads(nil, nil).heroes[HERO].skin == nil, "an old save wears a skin")
check(loads(nil, SKIN).heroes[HERO].skin == nil, "a skin nobody owns stays on")
check(loads("x", 5).heroes[HERO].skin == nil, "a broken save wears a skin")
check(loads({ [SKIN] = true }, SKIN).heroes[HERO].skin == SKIN, "a worn skin comes off on loading")
check(loads({ [SKIN] = true }, nil).heroes[HERO].skin == nil, "an owned skin goes on by itself on loading")
local later = loads({ [SKIN] = true, SomeLaterSkin = true, Bad = 5 }, "SomeLaterSkin")
check(later.heroes[HERO].skin == nil, "a skin this version doesn't know is worn")
check(later.skins.SomeLaterSkin == true, "a paid skin this version doesn't know was thrown away")
check(later.skins.Bad == nil, "a broken entry counts as owned")

-- 7. A whole maxed save: the battle and every number the game shows, worn and not.
local function pair(change)
	local off: any = Progress.template()
	Progress.maxEverything(off)
	check(off.skins[SKIN] == true, "the test save doesn't own the skin")
	check(off.heroes[HERO].skin == nil, "the test save wears the skin by itself")
	off.team = { HERO, OTHER }
	if change then
		change(off)
	end
	local on = copy(off)
	check(Progress.wearSkin(on, HERO, SKIN), "the test save can't wear it")
	return off, on
end
local off, on = pair(function(data)
	-- His own best pieces, an emblem and a pet: the skin goes on top of all of it.
	local worn = {}
	for _, piece in data.gear do
		local slot = require(replicated.Features.Gear.GearDefinitions)[piece.gearId].slot
		if not worn[slot] then
			worn[slot] = true
			piece.hero = HERO
		end
	end
	data.emblems[HERO] = next(require(replicated.Features.Emblems.EmblemDefinitions))
	data.equippedPet = data.pets[1].id
end)
local function bonuses(data)
	local passive = require(replicated.Features.Pets.PetStats).equippedPassive(data.pets, data.equippedPet)
	return EmblemStats.heroBonuses(data.gear, data.emblems, data.heroes, passive)
end
local function powerOf(data, heroId)
	local hero = data.heroes[heroId]
	return HeroStats.power(heroId, hero.level, hero.grade, bonuses(data)[heroId], hero.ascended)
end
ratio(powerOf(on, HERO), powerOf(off, HERO), POWER, "his power on a maxed save")
check(powerOf(on, OTHER) == powerOf(off, OTHER), "his skin changes another hero's power")
local team = { HERO }
ratio(
	HeroStats.teamPower(team, on.heroes, bonuses(on)),
	HeroStats.teamPower(team, off.heroes, bonuses(off)),
	POWER,
	"the team power number"
)
do
	-- A hero with no gear, emblem, bond or pet still gets it.
	local bare: any = Progress.template()
	bare.heroes[HERO] = { level = 1, xp = 0, grade = 0, bondLevel = 1, bondXp = 0, skin = SKIN }
	local all = EmblemStats.heroBonuses({}, {}, bare.heroes)
	check(all[HERO] ~= nil and all[HERO].skin == BONUS, "a hero with nothing else on loses the skin's bonus")
	check(EmblemStats.heroBonus({}, {}, HERO, 1, SKIN).skin == BONUS, "one hero's bonus leaves the skin out")
	check(EmblemStats.heroBonus({}, {}, HERO, 1).skin == 0, "a hero without a skin gets a bonus")
	check(EmblemStats.heroBonus({}, {}, OTHER, 1, SKIN).skin == 0, "another hero gets the skin's bonus")
end
local before, after = LeaderboardProgress.numbers(off), LeaderboardProgress.numbers(on)
check(after.power > before.power, "the POWER leaderboard doesn't count it")
check(after.hero >= before.hero, "the HERO leaderboard loses to it")

-- 8. In the battle: 1.25 times the HP, and everyone is told which skin he wears.
local function heroIn(data, change)
	local members = { Progress.battleMember(data, HERO, 1), Progress.battleMember(data, OTHER, 2) }
	if change then
		change(members)
	end
	local battle = BattleSim.new(members, Random.new(1), 1, false, Progress.battlePet(data))
	for _, info in BattleSim.snapshot(battle).fighters do
		if info.side == "Hero" and info.defId == HERO then
			return info, battle
		end
	end
	return nil, battle
end
local plainInfo, plainBattle = heroIn(off)
local wornInfo, wornBattle = heroIn(on)
check(plainInfo.skin == nil, "a fight without the skin says he wears one")
check(wornInfo.skin == SKIN, "a fight doesn't say he wears it")
ratio(wornInfo.maxHp, plainInfo.maxHp, 1 + BONUS, "his HP in a fight")
for _, info in BattleSim.snapshot(wornBattle).fighters do
	check(info.defId == HERO or info.skin == nil, `{info.defId} wears a skin in the fight`)
end
local function attackIn(battle)
	for _, fighter in battle.fighters do
		if fighter.side == "Hero" and fighter.defId == HERO then
			return fighter.attack
		end
	end
	return 0
end
ratio(attackIn(wornBattle), attackIn(plainBattle), 1 + BONUS, "his attack in a fight")

-- Putting it on in the menu starts the wave over with it; nothing changed starts nothing over.
local function membersOf(data)
	return { Progress.battleMember(data, HERO, 1), Progress.battleMember(data, OTHER, 2) }
end
check(
	#BattleSim.changeTeam(plainBattle, membersOf(off), Progress.battlePet(off)) == 0,
	"the same team starts the wave over"
)
check(
	#BattleSim.changeTeam(plainBattle, membersOf(on), Progress.battlePet(on)) > 0,
	"putting the skin on doesn't reach the fight"
)
-- A level gained in the fight grows him as it does without the skin.
do
	local low = copy(on)
	low.heroes[HERO].level = 50
	local _, battle = heroIn(low)
	local started = attackIn(battle)
	local up = copy(low)
	up.heroes[HERO].level = 51
	check(#BattleSim.setLevels(battle, membersOf(up)) > 0, "a level gained in the fight doesn't reach him")
	local plainLow = HeroStats.stats(HERO, 50, 5, nil).attack
	local plainUp = HeroStats.stats(HERO, 51, 5, nil).attack
	ratio(attackIn(battle) / started, 1, plainUp / plainLow, "a level gained in the skin")
end

-- 9. What other players see: his card, the player's picture and the leaderboards' stored cards.
local card = PlayersService.heroCard(on, HERO)
check(card ~= nil and card.skin == SKIN, "his card doesn't show it")
check(PlayersService.heroCard(off, HERO).skin == nil, "his card shows it when it's off")
local function stored(worn, heroId)
	local hero = { heroId = heroId, level = 5, grade = 1, bondLevel = 1, gear = {}, skin = worn }
	return LeaderboardRules.cleanCard({
		player = { userId = 1, name = "a", team = { hero }, icon = { heroId = heroId, skin = worn } },
		hero = hero,
		seen = 1,
	})
end
local kept = stored(SKIN, HERO)
check(kept.heroes[1].hero.skin == SKIN, "a stored hero loses the skin")
check(kept.player.icon.skin == SKIN, "a stored picture loses the skin")
check(kept.player.team[1].skin == SKIN, "a stored team loses the skin")
for _, bad in { "Nope", 5, true, {} } do
	local cleaned = stored(bad, HERO)
	check(
		cleaned.heroes[1].hero.skin == nil and cleaned.player.icon.skin == nil,
		`a stored card keeps "{tostring(bad)}"`
	)
end
check(stored(SKIN, OTHER).heroes[1].hero.skin == nil, "a stored card shows the skin on another hero")
local view = LeaderboardRules.view("Hero", { { userId = 1, score = 5 } }, 1, { [1] = kept }, 1, 5)
check(view.rows[1].hero.skin == SKIN, "the HERO board's row doesn't show it")
check(view.rows[1].look.icon.skin == SKIN, "a row's picture doesn't show it")

-- 10. The helpers the screens use.
check(same(Skins.of(HERO), { SKIN }), "SKINS doesn't list it on his page")
check(same(Skins.of(OTHER), { "ThunderHeroNewYear" }), "SKINS lists another hero's skin on Thunder Hero's page")
check(#Skins.of("StingerHero") == 0, "SKINS lists something for a hero without skins")
check(Skins.color(HERO, SKIN) ~= HeroDefinitions[HERO].color, "he's still green in the skin")
check(Skins.color(HERO, nil) == HeroDefinitions[HERO].color, "his own color changed")
check(Skins.color(OTHER, SKIN) == HeroDefinitions[OTHER].color, "another hero turns gold")

if #problems > 0 then
	return `FAILED {#problems} of {checks} checks:\n` .. table.concat(problems, "\n")
end
return `OK: {checks} checks`
