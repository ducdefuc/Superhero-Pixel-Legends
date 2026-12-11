--!strict
-- Uploaded pixel-art HUD icons, 9-slice UI button/panel sprites, and Play mode banners.
-- Always displayed with Enum.ResamplerMode.Pixelated so every pixel stays razor sharp.

local UiIcons = {
	-- Upgraded high-detail 16-bit superhero emblems
	Play = "rbxassetid://72457310473308",
	Heroes = "rbxassetid://101579296459438",
	Summon = "rbxassetid://132831447229028",
	Gem = "rbxassetid://122557780830148",
	Power = "rbxassetid://76827765555711",
	Star = "rbxassetid://98577914185478",
	-- The Divine rarity's galaxy star, shown in place of Star.
	DivineStar = "rbxassetid://86476985312211",
	Speed = "rbxassetid://111011563186493",
	Pause = "rbxassetid://94250055515642",
	Resume = "rbxassetid://132058374175302",
	Boss = "rbxassetid://85342608694763",
	Hp = "rbxassetid://76221615767321",
	Atk = "rbxassetid://135549444277490",
	Check = "rbxassetid://70506095586448",
	Lock = "rbxassetid://110745078908457",
	Spark = "rbxassetid://94185998439682",
	-- A crimson crest shield with a gold star, drawn like Spark (tools/ui/make_icons.py): the EMBLEMS
	-- card.
	Emblem = "rbxassetid://89626619648331",
	-- A crimson satchel, the left rail's BAG tile (tools/ui/make_icons.py): a stand-in until the
	-- owner's art.
	Bag = "rbxassetid://123850632270208",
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
	Roles = {
		Tank = "rbxassetid://137319079147083",
		Fighter = "rbxassetid://137502089156819",
		Range = "rbxassetid://111834798334897",
		Support = "rbxassetid://122493465198650",
	} :: { [string]: string },
	-- One per origin (see Origins), from tools/ui/make_icons.py.
	Origins = {
		Tech = "rbxassetid://88308404899085",
		Mutant = "rbxassetid://78904660947461",
		Skill = "rbxassetid://140154094227814",
		Science = "rbxassetid://111904953563763",
		Mystic = "rbxassetid://128380372718781",
		Cosmic = "rbxassetid://130051466507802",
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
		Raids = "rbxassetid://90985515011576",
		BossRush = "rbxassetid://89217439914912",
		Crisis = "rbxassetid://129881275084763",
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
		},
		Tiles = {
			Crimson = "rbxassetid://128046288510557",
			Cobalt = "rbxassetid://136648155561855",
			-- The PETS tile (tools/ui/make_ui_sprites.py).
			Emerald = "rbxassetid://128452773295846",
			-- The BAG tile.
			Amber = "rbxassetid://109008352996336",
		},
		Panels = {
			Gold = "rbxassetid://82345784301240",
			Steel = "rbxassetid://123514269510237",
			Crimson = "rbxassetid://135333532769858",
		},
	},
}

return UiIcons
