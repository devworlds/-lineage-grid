class_name BloodlineCatalog
extends RefCounted

static func display_name(bloodline_id: String) -> String:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return "Carapace"
		Ids.BLOODLINE_SPORE:
			return "Spore"
		Ids.BLOODLINE_VOLT:
			return "Volt"
		_:
			return bloodline_id


static func core_gene(bloodline_id: String) -> String:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return Ids.GENE_HEAVY_SHELL
		Ids.BLOODLINE_SPORE:
			return Ids.GENE_MYCELIUM_SPREAD
		Ids.BLOODLINE_VOLT:
			return Ids.GENE_ARC_RELAY
		_:
			return ""


static func signature_mutation(bloodline_id: String) -> String:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return Ids.MUTATION_SPIKED_HULL
		Ids.BLOODLINE_SPORE:
			return Ids.MUTATION_VOLATILE_BLOOM
		Ids.BLOODLINE_VOLT:
			return Ids.MUTATION_OVERCHARGE
		_:
			return ""


static func inbreeding_defect(bloodline_id: String) -> String:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return Ids.DEFECT_BRITTLE_MOLT
		Ids.BLOODLINE_SPORE:
			return Ids.DEFECT_AUTO_ROT
		Ids.BLOODLINE_VOLT:
			return Ids.DEFECT_SHORT_CIRCUIT
		_:
			return ""


static func max_hp(bloodline_id: String) -> int:
	match bloodline_id:
		Ids.BLOODLINE_CARAPACE:
			return 14
		Ids.BLOODLINE_SPORE:
			return 10
		Ids.BLOODLINE_VOLT:
			return 9
		_:
			return 8


static func starter_bloodlines() -> Array[String]:
	var ids: Array[String] = [
		Ids.BLOODLINE_CARAPACE,
		Ids.BLOODLINE_SPORE,
		Ids.BLOODLINE_VOLT,
	]
	return ids
