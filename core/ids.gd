class_name Ids
extends RefCounted

enum Team { PLAYER, ENEMY }

enum Tile { NONE, SPORE, ELECTRIFIED, PIT, WALL }

enum TargetKind { NONE, SELF, TILE, UNIT, ENEMY, ALLY, ANY_UNIT, DIRECTION }

enum IntentKind { ATTACK_TILE, ATTACK_LANE, CHARGE }

const BLOODLINE_CARAPACE: String = "carapace"
const BLOODLINE_SPORE: String = "spore"
const BLOODLINE_VOLT: String = "volt"

const GENE_HEAVY_SHELL: String = "heavy_shell"
const GENE_MYCELIUM_SPREAD: String = "mycelium_spread"
const GENE_ARC_RELAY: String = "arc_relay"

const MUTATION_SPIKED_HULL: String = "spiked_hull"
const MUTATION_VOLATILE_BLOOM: String = "volatile_bloom"
const MUTATION_OVERCHARGE: String = "overcharge"

const DEFECT_BRITTLE_MOLT: String = "brittle_molt"
const DEFECT_AUTO_ROT: String = "auto_rot"
const DEFECT_SHORT_CIRCUIT: String = "short_circuit"

const ENEMY_SKITTER: String = "skitter"
const ENEMY_LANCER: String = "lancer"
const ENEMY_CHARGER: String = "charger"

const EFFECT_RAM: String = "ram"
const EFFECT_BRACE: String = "brace"
const EFFECT_QUAKE_STEP: String = "quake_step"
const EFFECT_SHIELD_BASH: String = "shield_bash"
const EFFECT_FORTIFY: String = "fortify"
const EFFECT_IRON_CHARGE: String = "iron_charge"
const EFFECT_SEED_POD: String = "seed_pod"
const EFFECT_DETONATE: String = "detonate"
const EFFECT_PULL_TENDRIL: String = "pull_tendril"
const EFFECT_BLOOM: String = "bloom"
const EFFECT_CREEP: String = "creep"
const EFFECT_SPORE_MEND: String = "spore_mend"
const EFFECT_BLINK_DASH: String = "blink_dash"
const EFFECT_COIL_SHOT: String = "coil_shot"
const EFFECT_POLARITY_SWAP: String = "polarity_swap"
const EFFECT_ARC_BOLT: String = "arc_bolt"
const EFFECT_STATIC_STEP: String = "static_step"
const EFFECT_DISCHARGE: String = "discharge"
