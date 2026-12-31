--!strict
-- Uploaded pixel-art HUD icons, 9-slice UI button/panel sprites, and Play mode banners.
-- Always displayed with Enum.ResamplerMode.Pixelated so every pixel stays razor sharp.

local UiIcons = {
	-- Cohesive 20x20 16-bit superhero left-rail & HUD emblems (matching Summon's visual standard)
	Play = "rbxassetid://100403531991279",
	Heroes = "rbxassetid://77328347458580",
	Summon = "rbxassetid://132831447229028",
	Gem = "rbxassetid://122557780830148",
	Power = "rbxassetid://76827765555711",
	Star = "rbxassetid://98577914185478",
	-- Secret rarity's neon-purple star with a black heart (7 shown for Secret; tools/ui/make_icons.py).
	SecretStar = "rbxassetid://76781802787123",
	-- Divine rarity's sweeping Challenger gold/blue spiral galaxy emblem (1 shown for Divine).
	DivineStar = "rbxassetid://94413889422878",
	Speed = "rbxassetid://111011563186493",
	Pause = "rbxassetid://94250055515642",
	Resume = "rbxassetid://132058374175302",
	Boss = "rbxassetid://85342608694763",
	Hp = "rbxassetid://76221615767321",
	Atk = "rbxassetid://135549444277490",
	Check = "rbxassetid://70506095586448",
	Lock = "rbxassetid://110745078908457",
	Spark = "rbxassetid://94185998439682",
	-- 4-frame 16-bit pixel-art dash dust burst (96x64 per frame, 384x64 strip; src/assets/UI/vfx_dash_dust.png).
	DashDust = "rbxassetid://94642901397649",
	-- Crimson precision crosshair for CRIT chance and blazing comic starburst for CRIT DMG (tools/ui/make_icons.py).
	Crit = "rbxassetid://119113267177102",
	CritDmg = "rbxassetid://79808746672308",
	-- Round gold-rimmed crimson superhero medallion with a gold star (tools/ui/make_icons.py): EMBLEMS card & tokens.
	Emblem = "rbxassetid://71603559289044",
	-- Round milled pink coin with a four-point star (tools/ui/make_hud_icons.py), drawn apart from the
	-- Emblem medallion: the mythic token's BAG tile, CRAFT MYTHIC and the reveal's "+1 MYTHIC TOKEN".
	MythicToken = "rbxassetid://86731079200502",
	-- A four-leaf clover in the Infinity Gem's rainbow (tools/ui/make_lucky_icon.py): the Lucky Recruit, in the
	-- BAG and on the RECRUIT menu's INFINITY card.
	LuckyRecruit = "rbxassetid://138299872582698",
	-- The PLAYERS and STATS HUD buttons (tools/ui/make_hud_icons.py): two masked heroes, three rising bars.
	Players = "rbxassetid://124938012698411",
	Stats = "rbxassetid://134967851250391",
	-- Heroes > UPGRADE > GEAR (tools/ui/make_icons.py): the GEAR card's anvil and hammer, ore (REFORGE)
	-- and each story chapter's crafting material (CRAFT), by GearMaterials id.
	Forge = "rbxassetid://71015066585273",
	Ore = "rbxassetid://119743384971968",
	-- The GEAR screen's tabs: POWER UP's hammer, REFORGE's flame.
	Hammer = "rbxassetid://138424880162198",
	Flame = "rbxassetid://110439061155540",
	Materials = {
		StreetScrap = "rbxassetid://106696971180162",
		MobCoin = "rbxassetid://89253022834361",
		ShellCasing = "rbxassetid://120759735817152",
		HydraInsignia = "rbxassetid://89506280083985",
		SerumVial = "rbxassetid://125818287488377",
		SlagIron = "rbxassetid://125223410739679",
		LiveWire = "rbxassetid://75974550407453",
		ServoCore = "rbxassetid://95500699242827",
		MaskShard = "rbxassetid://120394207370406",
		OscorpIsotope = "rbxassetid://76379284013859",
		-- Act 2.
		VibraniumShard = "rbxassetid://92996703207388",
		IronwoodSplinter = "rbxassetid://131779487162810",
		KineticBead = "rbxassetid://82769220770257",
		TurbineBlade = "rbxassetid://105477251505493",
		PhasePrism = "rbxassetid://119814814246647",
		PymDust = "rbxassetid://81492268801833",
		TitaniumIngot = "rbxassetid://96758603396719",
		TargetingChip = "rbxassetid://88566849601346",
		ExtremisEmber = "rbxassetid://112572464751991",
		RingFragment = "rbxassetid://128732586816903",
		-- Act 3.
		MorphicGene = "rbxassetid://128101741871480",
		HunterAlloy = "rbxassetid://127548501253509",
		EnhancerVial = "rbxassetid://76020339932675",
		MagnetiteShard = "rbxassetid://96332271649942",
		FalloutGlass = "rbxassetid://72952842901419",
		DetonatorCore = "rbxassetid://102340101552990",
		SkrollScale = "rbxassetid://96542850159400",
		CelestialTablet = "rbxassetid://133673840679702",
		DeepEmerald = "rbxassetid://73806556241845",
		ChronalSand = "rbxassetid://140511389500250",
	} :: { [string]: string },
	-- The owner's dap-up, copied pixel for pixel (tools/ui/make_icons.py): Hero Bond buttons.
	Bond = "rbxassetid://101542324141659",
	-- Cohesive 20x20 left-rail emblems: leather-brown loot pouch (BAG), ivory paw-print egg (PETS),
	-- speech bubble (MORE), and faceted ruby-pink diamond (SHOP) (tools/ui/make_nav_icons.py).
	Bag = "rbxassetid://115734656531194",
	PetsNav = "rbxassetid://82296538280075",
	More = "rbxassetid://98660556720752",
	Shop = "rbxassetid://74730794227898",
	NotifyBadge = "rbxassetid://96543870703132",
	PortalBg = "rbxassetid://102128259362632",
	PortalGate = "rbxassetid://134478431649345",
	SummonGalaxy = "rbxassetid://72068487769055",
	ShockwaveRing = "rbxassetid://78710552113462",
	CardBack = "rbxassetid://137619244858313",
	SummonBannerBg = "rbxassetid://102316654825377",
	Pets = {
		HatcheryBg = "rbxassetid://127620590037199",
		CrackBurst = "rbxassetid://117211552139239",
		LightPillar = "rbxassetid://103516858355348",
		EggIcon = "rbxassetid://119200729979595",
		ChamberBg = "rbxassetid://89609372291424",
		IncubatorPod = "rbxassetid://87235072860629",
		ShellTop = "rbxassetid://121140193584870",
		ShellBottom = "rbxassetid://128685308861566",
		Sunburst = "rbxassetid://113482859253126",
		CrackLight = "rbxassetid://86756829764154",
		PawSpark = "rbxassetid://87815066344227",
		NestPad = "rbxassetid://140472660267179",
	},
	-- One per XP scroll size (HeroStats.SCROLL_ORDER), from tools/ui/make_icons.py.
	Scrolls = {
		small = "rbxassetid://106171625927503",
		medium = "rbxassetid://127931248978101",
		large = "rbxassetid://124807873105065",
	} :: { [string]: string },
	Roles = {
		Tank = "rbxassetid://137319079147083",
		Fighter = "rbxassetid://137502089156819",
		Range = "rbxassetid://111834798334897",
		Support = "rbxassetid://122493465198650",
	} :: { [string]: string },
	-- One per origin (see Origins), custom 16-bit origin emblems (src/assets/UI/icon_origin_*.png).
	Origins = {
		Tech = "rbxassetid://81037901425235",
		Mutant = "rbxassetid://111237626788123",
		Skill = "rbxassetid://106586718510971",
		Science = "rbxassetid://107924166114409",
		Mystic = "rbxassetid://107570124230322",
		Cosmic = "rbxassetid://78559067392017",
	} :: { [string]: string },
	-- One per status effect (see StatusEffects), from tools/ui/make_icons.py: a 16x16 badge, red
	-- rimmed for a debuff and green for a buff.
	Status = {
		Burn = "rbxassetid://124529102357520",
		Poison = "rbxassetid://140521539168954",
		Bleed = "rbxassetid://74347559052010",
		Freeze = "rbxassetid://112835091445655",
		Stun = "rbxassetid://96141212845698",
		TimeStop = "rbxassetid://74074473010243",
		Slow = "rbxassetid://72545947272729",
		Weaken = "rbxassetid://98134419382762",
		ArmorBreak = "rbxassetid://94646816547336",
		Confuse = "rbxassetid://83176426399776",
		Blind = "rbxassetid://83176426399776",
		Seal = "rbxassetid://122150120873023",
		Despair = "rbxassetid://111273256119436",
		Moonless = "rbxassetid://76979973795753",
		Flattened = "rbxassetid://117596181353847",
		Shield = "rbxassetid://131224882193858",
		Regen = "rbxassetid://128254891161836",
		Haste = "rbxassetid://128535014708912",
		Might = "rbxassetid://125251724231630",
		Guard = "rbxassetid://126306724893448",
		Taunt = "rbxassetid://116444387884989",
		Undying = "rbxassetid://121162502579684",
		Reflect = "rbxassetid://96194611189383",
	} :: { [string]: string },
	Banners = {
		Story = "rbxassetid://134975302744386",
		-- The RAIDS card (tools/ui/make_raid_art.py, RD3): the four raid bosses before pillars of light,
		-- the owner's pick (2026-12-15) over the UI overhaul's painted banner (banner_raids.png,
		-- rbxassetid://90985515011576).
		Raids = "rbxassetid://129967169470810",
		BossRush = "rbxassetid://89217439914912",
		Crisis = "rbxassetid://129881275084763",
		-- The ORIGIN BOSS card (tools/ui/make_origin_boss_art.py): the six bosses before the origin ring.
		OriginBoss = "rbxassetid://111911722773283",
		-- The WORLD BOSS card (tools/ui/make_world_boss_art.py): the three bosses before a ring in their colors.
		WorldBoss = "rbxassetid://72426486445561",
	} :: { [string]: string },
	-- The World Boss loot bags (tools/ui/make_world_boss_art.py, from their gear sheets' first cell), by bag id:
	-- the BAG's icon and the OPEN reveal's picture.
	WorldBossBags = {
		CosmicLootBag = "rbxassetid://86814991563228",
		EternitysLootBag = "rbxassetid://92226139789633",
		CosmicCreatorsLootBag = "rbxassetid://103912764736791",
	} :: { [string]: string },
	Slices = {
		Buttons = {
			Crimson = "rbxassetid://117298874205366",
			Cobalt = "rbxassetid://88553770380558",
			Gold = "rbxassetid://136074904814506",
			Emerald = "rbxassetid://117858735566771",
			Cyan = "rbxassetid://135110069916169",
			Purple = "rbxassetid://107549375220801",
			Slate = "rbxassetid://95112016715669",
			-- An unchosen tab in the arena (tools/ui/make_arena_art.py).
			Stone = "rbxassetid://72339916409449",
			-- The GEAR screen's blacksmith look (owner, 2026-12-11): hot metal, forged iron, brass.
			Ember = "rbxassetid://76234501545539",
			Iron = "rbxassetid://111348661958268",
			Brass = "rbxassetid://129989816656684",
		},
		Tiles = {
			Crimson = "rbxassetid://128046288510557",
			Cobalt = "rbxassetid://136648155561855",
			-- The PETS tile (tools/ui/make_ui_sprites.py).
			Emerald = "rbxassetid://128452773295846",
			-- The BAG tile.
			Amber = "rbxassetid://109008352996336",
			-- The MORE tile.
			Cyan = "rbxassetid://91600549334220",
			-- The SHOP tile.
			Magenta = "rbxassetid://124589535990029",
		},
		Panels = {
			Gold = "rbxassetid://82345784301240",
			Steel = "rbxassetid://123514269510237",
			Crimson = "rbxassetid://135333532769858",
			-- The GEAR screen's riveted iron plate (SliceCenter 30, 30, 66, 66).
			Forge = "rbxassetid://115267839623710",
			-- The CELESTIAL RUSH screen's gilded cosmic-steel plate (SliceCenter 30, 30, 66, 66).
			Celestial = "rbxassetid://78437473211556",
		},
		-- The RAIDS screens' hand-pixelled 16-bit armored boss frames, riveted steel plates,
		-- recessed tactical display trays, and embossed metallic plaques (tools/ui/make_raid_slices.py).
		Raid = {
			Deceptive = "rbxassetid://130241124588880",
			Robot = "rbxassetid://106339127613832",
			Titan = "rbxassetid://130098925588583",
			Demise = "rbxassetid://91854677874361",
			Gold = "rbxassetid://120712683392737",
			Steel = "rbxassetid://88278367603243",
			-- Gold's shape without its color, to tint (a VIP level's border on the player card).
			Silver = "rbxassetid://82507787418937",
			Plate = "rbxassetid://125757663945317",
			Tray = "rbxassetid://140034911655425",
			Plaque = "rbxassetid://124641106173896",
		},
	},
	-- Celestial Rush (owner, 2026-12-13): the Celestial Seed and each Celestial's custom galaxy icon.
	CelestialSeed = "rbxassetid://127392374290968",
	CelestialGalaxies = {
		Teflan = "rbxassetid://89495421790961",
		Hargender = "rbxassetid://101803255872239",
		Gameon = "rbxassetid://139330037752728",
		Ezzon = "rbxassetid://135274716203927",
		Nezzran = "rbxassetid://120337400667573",
		Onege = "rbxassetid://84928587932492",
		Zyraan = "rbxassetid://137827578750991",
		Tiamout = "rbxassetid://70593096875617",
		Scataan = "rbxassetid://70792645692018",
		Arish = "rbxassetid://136097184919102",
	} :: { [string]: string },
	-- MORE hub & SETTINGS icons (tools/ui/make_more_icons.py).
	MoreMenu = {
		Rewards = "rbxassetid://75749749856038",
		Codes = "rbxassetid://84180780203061",
		Settings = "rbxassetid://84153069083228",
		Leaderboard = "rbxassetid://134411168890898",
		Auction = "rbxassetid://105486842271824",
		Guild = "rbxassetid://81008630280854",
	} :: { [string]: string },
	-- The HERO PASS page (tools/ui/make_hero_pass_art.py): Masteros's trophy hall and what stands in it, three screen
	-- pixels to one of the art's. The glows, the stud and the beam are white, to tint; the flame has 4 frames; the roads
	-- tile. The badge is the pass's picture everywhere else.
	HeroPass = {
		Hall = "rbxassetid://95949954496535",
		Stand = "rbxassetid://113240530797480",
		StandGlow = "rbxassetid://135008682295107",
		Milestone = "rbxassetid://138633142686921",
		MilestoneGlow = "rbxassetid://90885730951259",
		Dais = "rbxassetid://92198109424422",
		DaisGlow = "rbxassetid://95296126553204",
		Dial = "rbxassetid://129500536695903",
		Stud = "rbxassetid://80821554215979",
		Flame = "rbxassetid://108003548375412",
		Beam = "rbxassetid://111800827148611",
		Road = "rbxassetid://116947321124712",
		RoadLit = "rbxassetid://82643689971427",
		Badge = "rbxassetid://98411708108827",
	},
	-- ROUTINES (docs/ROUTINES.md): its button, the steps without an icon of their own, and its page's street through a day
	-- (tools/ui/make_routines_art.py).
	Routines = {
		Icon = "rbxassetid://137318409183423",
		Story = "rbxassetid://88984603381150",
		Raids = "rbxassetid://132998031948820",
		World = "rbxassetid://70405953523293",
		Day = "rbxassetid://77402099104174",
		Street = "rbxassetid://98818165982939",
		Route = "rbxassetid://77654857753131",
		Stop = "rbxassetid://79012091026800",
		StopLight = "rbxassetid://119748969054799",
		StopExtra = "rbxassetid://94148820844572",
		StopExtraLight = "rbxassetid://101575696079607",
		Board = "rbxassetid://108578321295536",
		Prize = "rbxassetid://127831826579381",
		Gems = "rbxassetid://72980475792409",
	},
	-- The New Year event (docs/NEW_YEAR_EVENT.md): a firework, its button, its two pages' scenes, the fireworks (white, to
	-- tint, and their white-hot part), a rocket, its smoke and the packs (tools/ui/make_new_year_art.py).
	NewYear = {
		Firework = "rbxassetid://94661132372155",
		Button = "rbxassetid://108505091561391",
		Sky = "rbxassetid://116501137514915",
		City = "rbxassetid://104892793393253",
		Hall = "rbxassetid://128133050109368",
		Ring = "rbxassetid://88200382537622",
		Dial = "rbxassetid://140471171630139",
		Rocket = "rbxassetid://100795132105690",
		Smoke = "rbxassetid://86006151837742",
		Bursts = {
			peony = "rbxassetid://116275517966422",
			crown = "rbxassetid://73280479768437",
			ring = "rbxassetid://120859937098016",
			willow = "rbxassetid://129326151745103",
			star = "rbxassetid://117573775815660",
			year = "rbxassetid://92678057523021",
		},
		Sparks = {
			peony = "rbxassetid://87743109744264",
			crown = "rbxassetid://122550249539176",
			ring = "rbxassetid://101576467739516",
			willow = "rbxassetid://108005323903791",
			star = "rbxassetid://75030961174471",
			year = "rbxassetid://74248260966045",
		},
		Packs = {
			Fireworks100 = "rbxassetid://127728945999067",
			Fireworks500 = "rbxassetid://75167239815216",
			Fireworks1500 = "rbxassetid://129145961455903",
			Fireworks5000 = "rbxassetid://140305949465809",
		},
	},
	-- The community window's chat bubble with a secret in it (tools/ui/make_community_icon.py).
	Community = "rbxassetid://80978824724691",
	-- The LEADERBOARD page's boards without an icon of their own (tools/ui/make_leaderboard_icons.py).
	Boards = {
		Level = "rbxassetid://110105322388975",
		Wave = "rbxassetid://70935953768482",
		Playtime = "rbxassetid://99054497716985",
	},
	Settings = {
		Damage = "rbxassetid://81100615101112",
		Shake = "rbxassetid://110924076031258",
		Flash = "rbxassetid://139198824908687",
		Comic = "rbxassetid://76982587603479",
		Audio = "rbxassetid://104235031883708",
		BattleAudio = "rbxassetid://111809521451379",
		MenuAudio = "rbxassetid://131697628702113",
	} :: { [string]: string },
	-- ORIGIN BOSS 6-wedge hexagonal comic-panel hub (tools/ui/make_origin_boss_hub.py).
	OriginHub = {
		Backdrop = "rbxassetid://129798409588109",
		Frame = "rbxassetid://115656695068687",
		HexGlow = "rbxassetid://102205530342386",
		Wedges = {
			ml = "rbxassetid://97814324526452",
			tl = "rbxassetid://93337732738273",
			tr = "rbxassetid://85024765611241",
			mr = "rbxassetid://123930656640550",
			br = "rbxassetid://78857006262885",
			bl = "rbxassetid://79945334850177",
		} :: { [string]: string },
		Bosses = {
			ml = "rbxassetid://132174731615707",
			tl = "rbxassetid://86998266080166",
			tr = "rbxassetid://120852655636913",
			mr = "rbxassetid://132919959438908",
			br = "rbxassetid://74579354782806",
			bl = "rbxassetid://134363541696812",
		} :: { [string]: string },
	},
	-- The Robux shop (tools/ui/make_shop_icons.py, docs/MONETIZATION.md): the rainbow Infinity Gem
	-- (the HUD gem's facets swept through the rainbow), each pack's gem pile and each pass's badge.
	InfinityGem = "rbxassetid://115663284042227",
	ShopArt = {
		Packs = {
			Pouch = "rbxassetid://120883499182363",
			Handful = "rbxassetid://101724885466651",
			Stack = "rbxassetid://105052232440069",
			Chest = "rbxassetid://105944357802082",
			Vault = "rbxassetid://114976775529612",
		} :: { [string]: string },
		Passes = {
			VIP = "rbxassetid://89622648175596",
			DoubleGems = "rbxassetid://102121126247550",
			DoublePlaytime = "rbxassetid://90427565243263",
			DoubleLuck = "rbxassetid://101189150910797",
			TripleSpeed = "rbxassetid://117303895437224",
			SkipReveal = "rbxassetid://122896767182836",
			DoubleHeroXp = "rbxassetid://73829079453075",
			DoubleDrops = "rbxassetid://75057896994848",
			SkipFight = "rbxassetid://120428470775354",
			AutoEquip = "rbxassetid://104257569748886",
			InstantEmblem = "rbxassetid://88919701903687",
			BiggerBag = "rbxassetid://104312029483500",
			BiggerPetBag = "rbxassetid://103029579607470",
			AutoSell = "rbxassetid://87323912769307",
			MultiSell = "rbxassetid://112418133809046",
		} :: { [string]: string },
	},
	-- The Emperor God event's Doom Tokens (tools/events/make_doom_art.py): the coin, the Doom Crystal whole,
	-- cracked and about to burst (one size, so one swaps for the next), its shards and the Robux packs' piles.
	Doom = {
		Token = "rbxassetid://139864710490358",
		Crystal = {
			"rbxassetid://75145595894066",
			"rbxassetid://98919075953005",
			"rbxassetid://90088957890050",
		},
		Shards = {
			"rbxassetid://111556892476107",
			"rbxassetid://135940934824740",
			"rbxassetid://97983263830430",
		},
		Packs = {
			TokenPouch = "rbxassetid://74489432667502",
			TokenSack = "rbxassetid://103417938699502",
			TokenChest = "rbxassetid://83981503583863",
			TokenVault = "rbxassetid://82932466282410",
		} :: { [string]: string },
	},
	-- The arena's coin and ticket (tools/ui/make_arena_icons.py), and the colosseum its screens are built from
	-- (tools/ui/make_arena_art.py lists what each picture is; Client/Arena/ArenaTheme puts them up).
	Arena = {
		Token = "rbxassetid://94044940815459",
		Ticket = "rbxassetid://95236061484773",
		-- The ranks' crests, BRONZE to CHALLENGER.
		Ranks = {
			"rbxassetid://117686935851561",
			"rbxassetid://88522808363430",
			"rbxassetid://112271673722335",
			"rbxassetid://133803075636457",
			"rbxassetid://113293686849509",
			"rbxassetid://131390684059432",
		},
		-- The same at twice the size, for the rank up scene.
		RanksLarge = {
			"rbxassetid://82229104677646",
			"rbxassetid://93686017451672",
			"rbxassetid://73261979017135",
			"rbxassetid://83996909614775",
			"rbxassetid://92542363453780",
			"rbxassetid://95411364322131",
		},
		GateFront = "rbxassetid://96052592547478",
		GateBack = "rbxassetid://122987500716574",
		Portcullis = "rbxassetid://91547440357886",
		Lion = "rbxassetid://70956310467991",
		Statue = "rbxassetid://116375904480541",
		Pedestal = "rbxassetid://123129748375955",
		Chest = "rbxassetid://108634633778408",
		ChestOpen = "rbxassetid://136020235259793",
		BannerCloth = "rbxassetid://130237627549761",
		BannerTrim = "rbxassetid://120618291486544",
		Edge = "rbxassetid://108377921199369",
		Corner = "rbxassetid://117109946689322",
		Title = "rbxassetid://100402116424798",
		Pillar = "rbxassetid://105974600001970",
		Torch = "rbxassetid://104276573050404",
		Laurel = "rbxassetid://106563617709863",
		LaurelLarge = "rbxassetid://118079480929030",
		AwningRed = "rbxassetid://109035351100711",
		AwningViolet = "rbxassetid://125352937139824",
		ShieldHeld = "rbxassetid://100264451665000",
		ShieldBroken = "rbxassetid://102440098863778",
		-- Card trims, the size of Slices.Raid's.
		FrameStone = "rbxassetid://87693186181238",
		FrameGold = "rbxassetid://73079294389619",
		FramePale = "rbxassetid://79754434997285",
	},
	-- The guilds' night city and headquarters (tools/ui/make_guild_art.py lists what each picture is; Client/Guild puts
	-- them up). Emblems: one white sheet (GuildBanners).
	Guild = {
		Emblems = "rbxassetid://87255869350297",
		BannerCloth = "rbxassetid://107091780739374",
		BannerTrim = "rbxassetid://77144289729789",
		Sky = "rbxassetid://99706418115445",
		-- The skyline's three tower designs: each part, and what of it is tinted in the banner's color.
		Towers = {
			{
				roof = "rbxassetid://95225981032117",
				roofTrim = "rbxassetid://102293762863397",
				body = "rbxassetid://103194887856397",
				bodyTrim = "rbxassetid://81858730425477",
				base = "rbxassetid://99207475048523",
				baseTrim = "rbxassetid://124109941239644",
			},
			{
				roof = "rbxassetid://93349023413453",
				roofTrim = "rbxassetid://138419356011573",
				body = "rbxassetid://109737675525764",
				bodyTrim = "rbxassetid://136923023158896",
				base = "rbxassetid://91810807412315",
				baseTrim = "rbxassetid://74417586104427",
			},
			{
				roof = "rbxassetid://72637177268130",
				roofTrim = "rbxassetid://131772507929796",
				body = "rbxassetid://101478351888062",
				bodyTrim = "rbxassetid://130477202360339",
				base = "rbxassetid://83243387636737",
				baseTrim = "rbxassetid://84951289267733",
			},
		},
		Rooms = {
			War = "rbxassetid://124654178310899",
			Lab = "rbxassetid://131947164371079",
			Trophy = "rbxassetid://96045687433013",
			Missions = "rbxassetid://75098728903029",
			Hall = "rbxassetid://131120338906275",
			Vault = "rbxassetid://108558701419883",
		} :: { [string]: string },
		Roof = "rbxassetid://96812914334647",
		Slab = "rbxassetid://82377972530655",
		Projector = "rbxassetid://105159311439703",
		Beam = "rbxassetid://84894101475389",
		Spot = "rbxassetid://125878534007272",
		-- A card's trim (the size of Slices.Raid's), a window's border with its light strip, and a room's name plate.
		Frame = "rbxassetid://110661665369668",
		Panel = "rbxassetid://102488292250136",
		PanelLight = "rbxassetid://87837708959618",
		Sign = "rbxassetid://92486315167182",
		Token = "rbxassetid://88210765334265",
		-- VALOR: a medal, so it isn't taken for Power's lightning.
		Valor = "rbxassetid://98201124513202",
		-- One more fight against the guild boss, for Robux.
		Ticket = "rbxassetid://135067316097801",
		Crate = "rbxassetid://114882643424067",
		CrateOpen = "rbxassetid://73574872658285",
		-- CITY PATROL: the map, the street under it and a pin in white to tint.
		CityMap = "rbxassetid://113498358297404",
		Street = "rbxassetid://107714261225494",
		Pin = "rbxassetid://101394565585440",
		-- The loot bags, by id (GuildConfig.BAGS).
		Bags = {
			SilentKingsBag = "rbxassetid://119157088585777",
		} :: { [string]: string },
		-- The same for small icons on dark cards: lighter, with a rim.
		SmallBags = {
			SilentKingsBag = "rbxassetid://128915776457279",
		} :: { [string]: string },
		-- The pass's last two rewards until their own art is drawn.
		SecretHero = "rbxassetid://88369599099482",
		SecretSkin = "rbxassetid://70650607070890",
	},
	-- The 15 VIP crowns in one sheet, VIP 1 top-left and row by row (tools/ui/make_vip_crowns.py);
	-- the client's UI/VipCrown shows one.
	VipCrowns = { image = "rbxassetid://138134591909609", cell = Vector2.new(176, 144), columns = 5 },
	-- The VIP seasons' looks (tools/ui/make_season_looks.py); the client's UI/SeasonLook shows one. The champions'
	-- crowns, first to third; then a sheet for each of VipSeasonConfig.THEMES: `columns` cells a row, the crowns first
	-- and the borders from `bordersAt` pixels down, each with the plain one and then the animated one's `frames`.
	ChampionCrowns = { image = "rbxassetid://98007420260435", cell = Vector2.new(224, 184) },
	Seasons = {
		images = {
			"rbxassetid://72479896017522",
			"rbxassetid://137001883660352",
			"rbxassetid://84460080603921",
			"rbxassetid://71975158849908",
			"rbxassetid://82361717344555",
		},
		crown = Vector2.new(176, 144),
		border = Vector2.new(192, 192),
		columns = 5,
		bordersAt = 288,
		frames = 8,
	},
}

return UiIcons
