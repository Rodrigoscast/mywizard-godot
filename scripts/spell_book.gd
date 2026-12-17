class_name SpellBook
extends RefCounted
## Stable mana/cooldown values; only completed stages unlock spells.

const SPELLS := [
	{"id": "fireball", "name": "Bola de fogo", "mana": 2.0, "cooldown": 0.34, "damage": 1, "unlock_stage": 0, "short": "FOGO", "color": Color("#ffa65a")},
	{"id": "frost_nova", "name": "Nova gelida", "mana": 4.0, "cooldown": 5.0, "damage": 2, "unlock_stage": 1, "short": "GELO", "color": Color("#85dfff")},
	{"id": "arcane_lance", "name": "Lanca arcana", "mana": 3.0, "cooldown": 1.3, "damage": 3, "unlock_stage": 3, "short": "ARC", "color": Color("#c28bff")},
	{"id": "flame_pillar", "name": "Circulo de chamas", "mana": 5.0, "cooldown": 7.0, "damage": 1, "unlock_stage": 5, "short": "CHAMA", "color": Color("#ff774e")},
	{"id": "chain_lightning", "name": "Raio em cadeia", "mana": 6.0, "cooldown": 8.0, "damage": 3, "unlock_stage": 7, "short": "RAIO", "color": Color("#ffea79")},
	{"id": "meteor", "name": "Meteoro arcano", "mana": 8.0, "cooldown": 11.0, "damage": 5, "unlock_stage": 9, "short": "MET", "color": Color("#ff82d7")},
]

static func get_spell(id: String) -> Dictionary:
	for spell in SPELLS:
		if spell["id"] == id:
			return spell
	return {}

static func unlocked_spell_ids(completed_stage: int) -> Array[String]:
	var result: Array[String] = []
	for spell in SPELLS:
		if completed_stage >= int(spell["unlock_stage"]):
			result.append(spell["id"])
	return result

static func reward_for_stage(stage: int) -> Dictionary:
	for spell in SPELLS:
		if stage != 0 and stage == int(spell["unlock_stage"]):
			return spell
	return {}
