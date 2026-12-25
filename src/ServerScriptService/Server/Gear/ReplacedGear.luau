--!strict
-- Gear pieces that were taken out of the game, and the piece a player's copy becomes. Act 1 had four Rare
-- pieces a chapter, and every chapter now has three, one for each slot; the owner had the spare one of each
-- chapter taken out and players' copies replaced by the one that stays (2026-12-24). It's the Rare of the
-- same slot in the same chapter, so whoever wears it keeps wearing it: same grade, same power-up level.
--
-- It runs every time a save loads (Progress.normalize), not once: an older server can still drop one of
-- these, and a trade cut short gives its pieces back just before that. So a line here stays for good, and
-- none of these ids may be used for a new piece. (The auction house never holds one: it takes no Rares.)

return table.freeze({
	BrassKnuckles = "BaseballBat",
	BodyguardVest = "MafiaSuit",
	RiotShield = "CombatMedicPouch",
	HydraCombatHelmet = "HydraBattleVest",
	EnergyCell = "ScientistsGoggles",
	IndustrialHelmet = "ReinforcedSteelVest",
	ElectricalResistanceBoots = "InsulatedArmor",
	RepairModule = "TargetingVisor",
	DemonLanternCharm = "InnerDemonMask",
	OscorpHazardSuit = "OscorpExperimentalArmor",
} :: { [string]: string })
