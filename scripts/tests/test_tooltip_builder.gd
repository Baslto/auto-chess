# Run: godot --headless --script res://scripts/tests/test_tooltip_builder.gd
extends SceneTree

const TooltipBuilder := preload("res://scripts/ui/tooltip_builder.gd")
const UnitData := preload("res://scripts/data/unit_data.gd")
const AbilityEffectData := preload("res://scripts/data/ability_effect_data.gd")
const AbilityTrigger := preload("res://scripts/data/ability_trigger.gd")
const KeywordType := preload("res://scripts/data/keyword_type.gd")
const TargetMode := preload("res://scripts/data/target_mode.gd")
const RoleType := preload("res://scripts/data/role_type.gd")
const RarityType := preload("res://scripts/data/rarity_type.gd")

func _init() -> void:
	print("\n=== M12 TooltipBuilder Tests ===\n")
	var failed: int = 0
	var total: int = 0

	var tests: Array = [
		# unit_block
		["unit_block: minimal unit (no abilities)",       _test_unit_block_minimal],
		["unit_block: includes name, rarity, role, stats", _test_unit_block_basic_fields],
		["unit_block: omits Lvl when current_level <= 1", _test_unit_block_no_level],
		["unit_block: shows Lvl when current_level > 1",  _test_unit_block_with_level],
		["unit_block: shows XP progress when provided",   _test_unit_block_xp_progress],
		["unit_block: shows XP at level 1 too",           _test_unit_block_xp_level1],
		["unit_block: keywords with values",              _test_unit_block_keywords],
		["unit_block: targeting only when not default",   _test_unit_block_targeting],
		["unit_block: passive ability description",       _test_unit_block_passive],
		["unit_block: active ability with mana cost",     _test_unit_block_active],
		["unit_block: monster (rarity=-1) renders",       _test_unit_block_monster],
		# (real-unit smoke removed — roster rebuild M26+)
		["unit_block: real magma_titan with active",      _test_unit_block_real_monster],
		# status_block
		["status_block: BURN with stacks",                _test_status_burn],
		["status_block: POISON with stacks",              _test_status_poison],
		["status_block: STUN with ticks",                 _test_status_stun],
		["status_block: SLOW (no stacks)",                _test_status_slow],
		["status_block: SHIELD with value",               _test_status_shield],
		# HUD constants
		["HUD constants are non-empty strings",           _test_hud_constants],
		# Extended unit_block fields (UI Anbindung)
		["unit_block: action_targets > 1 shown",          _test_unit_block_action_targets],
		["unit_block: ally_target_mode shown",            _test_unit_block_ally_mode],
		["unit_block: crit_chance + while-hasted",        _test_unit_block_crit],
		["unit_block: kill_multiplier shown",             _test_unit_block_kill_mult],
		["unit_block: HP-scaled action damage",           _test_unit_block_hp_scaled],
		["unit_block: action_damage_mods conditional",    _test_unit_block_admm],
		["unit_block: extra_passives line",               _test_unit_block_extra_passive],
		# Extended effect descriptions
		["effect: ACTION_DAMAGE_MULT",                    _test_effect_admm],
		["effect: KEYWORD_MULTIPLY",                      _test_effect_kw_mult],
		["effect: KEYWORD_CONSUME_AS_DAMAGE",             _test_effect_kw_consume],
		["effect: SHIELD_CONSUME_AS_DAMAGE",              _test_effect_shield_consume],
		["effect: TARGET_MODE_SET",                       _test_effect_target_mode_set],
		["effect: CDR_APPLY",                             _test_effect_cdr],
		["effect: NEXT_N_ACTIONS_DAMAGE_MULT",            _test_effect_next_n],
		["effect: CRIT_GUARANTEED_CHARGES_ADD",           _test_effect_crit_charges],
		["effect: condition_self_hp_pct_below",           _test_effect_cond_hp],
		["effect: condition_target_stunned",              _test_effect_cond_stunned],
		["effect: condition_ctx_keyword",                 _test_effect_cond_ctx],
		["effect: value_from_caster_stat scaling note",   _test_effect_caster_scale],
		# New trigger labels
		["trigger: ON_DAMAGE",                            _test_trigger_on_damage],
		["trigger: ON_DAMAGE_THRESHOLD with param",       _test_trigger_dmg_threshold],
		["trigger: ON_ACTION_THRESHOLD with param",       _test_trigger_action_threshold],
		["trigger: ON_HIT_THRESHOLD with param",          _test_trigger_hit_threshold],
		# New target labels
		["target: HIGHEST_N_THREAT",                      _test_target_highest_n_threat],
		["target: RANDOM_ALLIES",                         _test_target_random_allies],
		["target: TARGET_ALLY_HIGHEST_DAMAGE",            _test_target_highest_dmg_ally],
	]

	for entry in tests:
		total += 1
		var test_name: String = entry[0]
		var fn: Callable = entry[1]
		var err: String = fn.call()
		if err.is_empty():
			print("  ✓ " + test_name)
		else:
			failed += 1
			print("  ✗ " + test_name + "\n      → " + err)

	print("\n=== %d / %d bestanden ===\n" % [total - failed, total])
	quit(1 if failed > 0 else 0)


# ── Helpers ───────────────────────────────────────────────────────────────────

func _make_unit() -> UnitData:
	var u := UnitData.new()
	u.unit_id = "test"
	u.display_name = "Test Unit"
	u.rarity = RarityType.UNCOMMON
	u.role = RoleType.FIGHTER
	u.cost = 2
	u.max_hp = 200
	u.attack_range = 1
	u.action_cooldown_ticks = 18
	u.base_threat = 6
	u.keywords = [KeywordType.DAMAGE]
	u.keyword_values = {KeywordType.DAMAGE: 30}
	return u

func _make_kw_effect(target: int, kw: int, value: int) -> AbilityEffectData:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = target
	ef.keyword = kw
	ef.value = value
	return ef


# ── unit_block ──────────────────────────────────────────────────────────────

func _test_unit_block_minimal() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u)
	if s.is_empty(): return "empty"
	if not s.contains("Test Unit"): return "missing name"
	return ""

func _test_unit_block_basic_fields() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Uncommon"): return "missing rarity"
	if not s.contains("FIGHTER"): return "missing role"
	if not s.contains("HP 200"): return "missing HP"
	if not s.contains("CD 0.9s"): return "missing CD"
	if not s.contains("Range 1"): return "missing Range"
	if not s.contains("Threat 6"): return "missing Threat"
	return ""

func _test_unit_block_no_level() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u, 1)
	if s.contains("Lvl"): return "should not show Lvl 1"
	s = TooltipBuilder.unit_block(u)
	if s.contains("Lvl"): return "should not show Lvl when level=0"
	return ""

func _test_unit_block_with_level() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u, 5)
	if not s.contains("Lvl 5"): return "missing 'Lvl 5'"
	return ""

func _test_unit_block_xp_progress() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u, 4, 12, 25)
	if not s.contains("Lvl 4"): return "missing Lvl"
	if not s.contains("XP 12/25"): return "missing XP progress"
	return ""

func _test_unit_block_xp_level1() -> String:
	var u := _make_unit()
	var s := TooltipBuilder.unit_block(u, 1, 5, 10)
	if not s.contains("Lvl 1"): return "missing Lvl 1"
	if not s.contains("XP 5/10"): return "missing XP progress at level 1"
	return ""

func _test_unit_block_keywords() -> String:
	var u := _make_unit()
	u.keywords = [KeywordType.DAMAGE, KeywordType.BURN]
	u.keyword_values = {KeywordType.DAMAGE: 30, KeywordType.BURN: 3}
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("DAMAGE(30)"): return "missing DAMAGE(30)"
	if not s.contains("BURN(3)"): return "missing BURN(3)"
	return ""

func _test_unit_block_targeting() -> String:
	var u := _make_unit()
	u.target_mode = TargetMode.HIGHEST_THREAT
	var s := TooltipBuilder.unit_block(u)
	if s.contains("Targeting:"):
		return "default targeting should be omitted"
	u.target_mode = TargetMode.LOWEST_HP
	s = TooltipBuilder.unit_block(u)
	if not s.contains("Targeting"): return "missing Targeting line"
	if not s.contains("LOWEST_HP"): return "missing LOWEST_HP"
	return ""

func _test_unit_block_passive() -> String:
	var u := _make_unit()
	u.passive_trigger = AbilityTrigger.ON_HIT_RECEIVED
	u.passive_effects = [_make_kw_effect(
		AbilityEffectData.Target.TARGET_CONTEXT, KeywordType.BURN, 3)]
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Passive"): return "missing Passive line"
	if not s.contains("ON_HIT_RECEIVED"): return "missing trigger label"
	if not s.contains("BURN"): return "missing effect keyword"
	return ""

func _test_unit_block_active() -> String:
	var u := _make_unit()
	u.mana_cost = 70
	u.active_effects = [_make_kw_effect(
		AbilityEffectData.Target.ALL_ENEMIES, KeywordType.STUN, 12)]
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Active"): return "missing Active line"
	if not s.contains("70 Mana"): return "missing mana cost"
	if not s.contains("STUN"): return "missing effect"
	return ""

func _test_unit_block_monster() -> String:
	var u := _make_unit()
	u.rarity = -1
	u.cost = 0
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Monster"): return "monster rarity should render as 'Monster'"
	return ""

func _test_unit_block_real_monster() -> String:
	var u: UnitData = ResourceLoader.load("res://data/monsters/magma_titan.tres")
	if u == null: return "magma_titan.tres not found"
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Magma Titan"): return "missing display name"
	if not s.contains("Active"): return "magma_titan should show Active"
	if not s.contains("80 Mana"): return "missing mana cost"
	return ""


# ── status_block ────────────────────────────────────────────────────────────

func _test_status_burn() -> String:
	var s := TooltipBuilder.status_block(KeywordType.BURN, 5)
	if not s.contains("Burn"): return "missing Burn label"
	if not s.contains("5"): return "missing stack count"
	if not s.contains("10 Ticks"): return "missing tick interval explanation"
	return ""

func _test_status_poison() -> String:
	var s := TooltipBuilder.status_block(KeywordType.POISON, 3)
	if not s.contains("Poison"): return "missing label"
	if not s.contains("3"): return "missing stack count"
	if not s.contains("15 Ticks"): return "missing interval"
	if not s.contains("Shield"): return "should mention shield ignore"
	return ""

func _test_status_stun() -> String:
	var s := TooltipBuilder.status_block(KeywordType.STUN, 12)
	if not s.contains("Stun"): return "missing label"
	if not s.contains("12"): return "missing tick count"
	return ""

func _test_status_slow() -> String:
	var s := TooltipBuilder.status_block(KeywordType.SLOW, 0)
	if not s.contains("Slow"): return "missing label"
	return ""

func _test_status_shield() -> String:
	var s := TooltipBuilder.status_block(KeywordType.SHIELD, 50)
	if not s.contains("Shield"): return "missing label"
	if not s.contains("50"): return "missing value"
	return ""


# ── HUD constants ───────────────────────────────────────────────────────────

func _test_hud_constants() -> String:
	if TooltipBuilder.HUD_GOLD.is_empty(): return "HUD_GOLD empty"
	if TooltipBuilder.HUD_PRESTIGE.is_empty(): return "HUD_PRESTIGE empty"
	if TooltipBuilder.HUD_WINS.is_empty(): return "HUD_WINS empty"
	if TooltipBuilder.HUD_ROUND.is_empty(): return "HUD_ROUND empty"
	if TooltipBuilder.HUD_LEVEL.is_empty(): return "HUD_LEVEL empty"
	return ""


# ── Extended unit_block fields ─────────────────────────────────────────────

func _test_unit_block_action_targets() -> String:
	var u := _make_unit()
	u.action_targets = 3
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Action Targets: 3"): return "missing action_targets line"
	return ""


func _test_unit_block_ally_mode() -> String:
	var u := _make_unit()
	u.ally_target_mode = TargetMode.HIGHEST_DAMAGE
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Targeting (allies)"): return "missing ally targeting line"
	if not s.contains("HIGHEST_DAMAGE"): return "missing mode label"
	return ""


func _test_unit_block_crit() -> String:
	var u := _make_unit()
	u.crit_chance = 15
	u.crit_chance_while_hasted = 20
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Crit Chance"): return "missing crit line"
	if not s.contains("15%"): return "missing base crit"
	if not s.contains("while Hasted"): return "missing while-hasted hint"
	return ""


func _test_unit_block_kill_mult() -> String:
	var u := _make_unit()
	u.kill_multiplier_pct = 150
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Kill-Multiplier"): return "missing kill-mult line"
	if not s.contains("1.50"): return "missing × 1.50"
	return ""


func _test_unit_block_hp_scaled() -> String:
	var u := _make_unit()
	u.damage_from_caster_stat = "max_hp"
	u.damage_scale_percent = 4
	var s := TooltipBuilder.unit_block(u)
	# _make_unit setzt keyword_values[DAMAGE]=30 → Flat + Scale-Anteil.
	if not s.contains("Action DMG: 30 + 4%"): return "missing flat + scale combo"
	if not s.contains("max HP"): return "missing caster stat label"
	# Scaling-only Variante: flat=0 → nur Skalierungs-Anteil.
	u.keyword_values = {KeywordType.DAMAGE: 0}
	var s2 := TooltipBuilder.unit_block(u)
	if not s2.contains("Action DMG: 4%"): return "missing scale-only line"
	if s2.contains("0 + "): return "should not show flat 0"
	return ""


func _test_unit_block_admm() -> String:
	var u := _make_unit()
	var mod := AbilityEffectData.new()
	mod.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	mod.value = 50
	mod.condition_self_hp_pct_below = 50
	u.action_damage_mods = [mod]
	var s := TooltipBuilder.unit_block(u)
	if not s.contains("Conditional"): return "missing conditional line"
	if not s.contains("+50% DMG"): return "missing pct"
	if not s.contains("HP < 50%"): return "missing condition text"
	return ""


func _test_unit_block_extra_passive() -> String:
	var u := _make_unit()
	var pd := preload("res://scripts/data/passive_data.gd").new()
	pd.trigger = AbilityTrigger.ON_SHIELD_BREAK
	pd.effects = [_make_kw_effect(AbilityEffectData.Target.TARGET_CONTEXT,
			KeywordType.DAMAGE, 50)]
	u.extra_passives = [pd]
	var s := TooltipBuilder.unit_block(u)
	if s.count("Passive:") != 1: return "expected 1 passive (extra only); got %d" % s.count("Passive:")
	if not s.contains("ON_SHIELD_BREAK"): return "missing trigger label"
	return ""


# ── Effect descriptions ────────────────────────────────────────────────────

func _test_effect_admm() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.ACTION_DAMAGE_MULT
	ef.value = 50
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_ACTION, 0.0, [ef])
	if not s.contains("Action-DMG ×1.50"): return "wrong format: %s" % s
	return ""


func _test_effect_kw_mult() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_MULTIPLY
	ef.target = AbilityEffectData.Target.ALL_ENEMIES
	ef.keyword = KeywordType.POISON
	ef.value = 200
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("POISON ×2.00"): return "missing × 2.00"
	return ""


func _test_effect_kw_consume() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_CONSUME_AS_DAMAGE
	ef.target = AbilityEffectData.Target.ALL_ENEMIES
	ef.keyword = KeywordType.POISON
	ef.value = 25
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("POISON Stacks"): return "missing keyword label"
	if not s.contains("×25"): return "missing × value"
	if not s.contains("consume"): return "missing consume label"
	return ""


func _test_effect_shield_consume() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.SHIELD_CONSUME_AS_DAMAGE
	ef.target = AbilityEffectData.Target.TARGET_CONTEXT
	ef.value = 150
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("Shield ×150%"): return "missing shield-consume format"
	return ""


func _test_effect_target_mode_set() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.TARGET_MODE_SET
	ef.target = AbilityEffectData.Target.SELF
	ef.value = TargetMode.LOWEST_MAX_HP
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_KILL, 0.0, [ef])
	if not s.contains("Targeting →"): return "missing targeting prefix"
	if not s.contains("LOWEST_MAX_HP"): return "missing mode label"
	return ""


func _test_effect_cdr() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.CDR_APPLY
	ef.target = AbilityEffectData.Target.ALL_ALLIES
	ef.value = 20    # 1s
	var s := TooltipBuilder.ability_description(AbilityTrigger.COMBAT_START, 0.0, [ef])
	if not s.contains("CDR 1s"): return "missing CDR 1s: got %s" % s
	return ""


func _test_effect_next_n() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.NEXT_N_ACTIONS_DAMAGE_MULT
	ef.value = 100
	ef.target_param = 4
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("Nächste 4 Actions"): return "missing N actions text"
	if not s.contains("×2.00"): return "missing × 2.00"
	return ""


func _test_effect_crit_charges() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.CRIT_GUARANTEED_CHARGES_ADD
	ef.target = AbilityEffectData.Target.SELF
	ef.value = 1
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("+1 garantierte Crits"): return "missing crit charges text"
	return ""


func _test_effect_cond_hp() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.STAT_BONUS
	ef.target = AbilityEffectData.Target.SELF
	ef.stat = "damage"
	ef.value = 10
	ef.condition_self_hp_pct_below = 50
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_ACTION, 0.0, [ef])
	if not s.contains("HP < 50%"): return "missing HP condition"
	return ""


func _test_effect_cond_stunned() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = AbilityEffectData.Target.TARGET_CONTEXT
	ef.keyword = KeywordType.POISON
	ef.value = 3
	ef.condition_target_stunned = 1
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_ACTION, 0.0, [ef])
	if not s.contains("Ziel stunned"): return "missing stunned condition"
	return ""


func _test_effect_cond_ctx() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = AbilityEffectData.Target.NEAREST_N
	ef.target_param = 2
	ef.keyword = KeywordType.BURN
	ef.value = 5
	ef.condition_ctx_keyword = KeywordType.BURN
	ef.condition_ctx_value_min = 1
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_KILL, 0.0, [ef])
	if not s.contains("ctx hat ≥1 BURN"): return "missing ctx condition: %s" % s
	return ""


func _test_effect_caster_scale() -> String:
	var ef := AbilityEffectData.new()
	ef.effect = AbilityEffectData.Effect.KEYWORD_APPLY
	ef.target = AbilityEffectData.Target.TARGET_CONTEXT
	ef.keyword = KeywordType.SHIELD
	ef.value_from_caster_stat = "max_hp"
	ef.value_scale_percent = 20
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("[20% × max HP]"): return "missing scaling note: %s" % s
	return ""


# ── New trigger labels ──────────────────────────────────────────────────────

func _test_trigger_on_damage() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.SELF, KeywordType.SHIELD, 10)
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_DAMAGE, 0.0, [ef])
	if not s.contains("ON_DAMAGE"): return "missing trigger label"
	return ""


func _test_trigger_dmg_threshold() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.SELF, KeywordType.DAMAGE, 0)
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_DAMAGE_THRESHOLD, 300.0, [ef])
	if not s.contains("(every 300 dmg)"): return "missing dmg threshold param: %s" % s
	return ""


func _test_trigger_action_threshold() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.SELF, KeywordType.DAMAGE, 0)
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_ACTION_THRESHOLD, 5.0, [ef])
	if not s.contains("(every 5 actions)"): return "missing action threshold param: %s" % s
	return ""


func _test_trigger_hit_threshold() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.TARGET_CONTEXT, KeywordType.STUN, 30)
	var s := TooltipBuilder.ability_description(AbilityTrigger.ON_HIT_THRESHOLD, 4.0, [ef])
	if not s.contains("(every 4 hits)"): return "missing hit threshold param: %s" % s
	return ""


# ── New target labels ──────────────────────────────────────────────────────

func _test_target_highest_n_threat() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.HIGHEST_N_THREAT,
			KeywordType.DAMAGE, 50)
	ef.target_param = 2
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("2 Feinde mit höchstem Threat"): return "missing label: %s" % s
	return ""


func _test_target_random_allies() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.RANDOM_ALLIES,
			KeywordType.HASTE, 40)
	ef.target_param = 2
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("2 zufällige Verbündete"): return "missing label: %s" % s
	return ""


func _test_target_highest_dmg_ally() -> String:
	var ef := _make_kw_effect(AbilityEffectData.Target.TARGET_ALLY_HIGHEST_DAMAGE,
			KeywordType.SHIELD, 30)
	var s := TooltipBuilder.ability_description(AbilityTrigger.MANA_FULL, 0.0, [ef])
	if not s.contains("DMG-stärksten Verbündeten"): return "missing label: %s" % s
	return ""
