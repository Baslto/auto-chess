class_name UnitPool
extends RefCounted

const UnitData := preload("res://scripts/data/unit_data.gd")

# Phase-5 Theme-Roster — 134 .tres files across 12 themes. Cross-units
# (e.g., Tian Mo with Xianxia+KMR tags) live as ONE .tres referenced from
# the primary theme's directory.
#
# Pre-Phase-5 legacy units have been removed (data/units/*.tres deleted).
# Re-run scripts/tools/generate_<theme>_units.gd to regenerate any theme.
const _ALL_UNITS: Array = [
	# Xianxia — 16 units (M42)
	preload("res://data/units/themes/xianxia/tie_yi.tres"),
	preload("res://data/units/themes/xianxia/fu_yan.tres"),
	preload("res://data/units/themes/xianxia/ling_shou.tres"),
	preload("res://data/units/themes/xianxia/su_yi.tres"),
	preload("res://data/units/themes/xianxia/mecha_cultivator.tres"),
	preload("res://data/units/themes/xianxia/office_cultivator.tres"),
	preload("res://data/units/themes/xianxia/gang_shen.tres"),
	preload("res://data/units/themes/xianxia/yao_shi.tres"),
	preload("res://data/units/themes/xianxia/jian_ling.tres"),
	preload("res://data/units/themes/xianxia/fenghuang.tres"),
	preload("res://data/units/themes/xianxia/lei_tian.tres"),
	preload("res://data/units/themes/xianxia/bai_mei.tres"),
	preload("res://data/units/themes/xianxia/tian_jian.tres"),
	preload("res://data/units/themes/xianxia/long_yan.tres"),
	preload("res://data/units/themes/xianxia/tian_mo.tres"),
	preload("res://data/units/themes/xianxia/qinglong.tres"),

	# Korean Murim Returner — 14 KMR-primary (Tian Mo shared via xianxia/) (M43)
	preload("res://data/units/themes/kmr/joo_hee.tres"),
	preload("res://data/units/themes/kmr/hyun_sung.tres"),
	preload("res://data/units/themes/kmr/shadow_soldier.tres"),
	preload("res://data/units/themes/kmr/soo_yeon.tres"),
	preload("res://data/units/themes/kmr/tae_kyung.tres"),
	preload("res://data/units/themes/kmr/hwa_yeon.tres"),
	preload("res://data/units/themes/kmr/cure_returner.tres"),
	preload("res://data/units/themes/kmr/slime_returner.tres"),
	preload("res://data/units/themes/kmr/han_bin.tres"),
	preload("res://data/units/themes/kmr/eruhaben.tres"),
	preload("res://data/units/themes/kmr/rok_soo.tres"),
	preload("res://data/units/themes/kmr/jin_yong.tres"),
	preload("res://data/units/themes/kmr/jin_woo.tres"),
	preload("res://data/units/themes/kmr/choi_han.tres"),

	# Yokai — 9 units (M46)
	preload("res://data/units/themes/yokai/kappa.tres"),
	preload("res://data/units/themes/yokai/inugami_doge.tres"),
	preload("res://data/units/themes/yokai/tanuki.tres"),
	preload("res://data/units/themes/yokai/pop_idol_kitsune.tres"),
	preload("res://data/units/themes/yokai/nure_onna.tres"),
	preload("res://data/units/themes/yokai/tengu.tres"),
	preload("res://data/units/themes/yokai/yurei.tres"),
	preload("res://data/units/themes/yokai/kitsune.tres"),
	preload("res://data/units/themes/yokai/oni.tres"),

	# Nordic — 9 units (M47)
	preload("res://data/units/themes/nordic/einherjar.tres"),
	preload("res://data/units/themes/nordic/skald.tres"),
	preload("res://data/units/themes/nordic/berserker.tres"),
	preload("res://data/units/themes/nordic/magical_valkyrie.tres"),
	preload("res://data/units/themes/nordic/cyber_viking.tres"),
	preload("res://data/units/themes/nordic/voelva.tres"),
	preload("res://data/units/themes/nordic/valkyrie.tres"),
	preload("res://data/units/themes/nordic/jotunn.tres"),
	preload("res://data/units/themes/nordic/thor.tres"),

	# Fey — 9 units (M48)
	preload("res://data/units/themes/fey/pixie.tres"),
	preload("res://data/units/themes/fey/phooka.tres"),
	preload("res://data/units/themes/fey/dryad.tres"),
	preload("res://data/units/themes/fey/punk_banshee.tres"),
	preload("res://data/units/themes/fey/druid.tres"),
	preload("res://data/units/themes/fey/beast_druid.tres"),
	preload("res://data/units/themes/fey/banshee.tres"),
	preload("res://data/units/themes/fey/unicorn.tres"),
	preload("res://data/units/themes/fey/treant.tres"),

	# Roboter — 14 units (M49)
	preload("res://data/units/themes/robots/wart_1.tres"),
	preload("res://data/units/themes/robots/wache_2.tres"),
	preload("res://data/units/themes/robots/boost_3.tres"),
	preload("res://data/units/themes/robots/merc_7.tres"),
	preload("res://data/units/themes/robots/scout_5.tres"),
	preload("res://data/units/themes/robots/inferno_1.tres"),
	preload("res://data/units/themes/robots/cryo_x.tres"),
	preload("res://data/units/themes/robots/medic_12.tres"),
	preload("res://data/units/themes/robots/emp_9.tres"),
	preload("res://data/units/themes/robots/rust_bucket_666.tres"),
	preload("res://data/units/themes/robots/mahou_delta.tres"),
	preload("res://data/units/themes/robots/goliath_mk4.tres"),
	preload("res://data/units/themes/robots/phantom_delta.tres"),
	preload("res://data/units/themes/robots/overlord_omega.tres"),

	# Piraten — 13 units (M50)
	preload("res://data/units/themes/pirates/cabin_boy.tres"),
	preload("res://data/units/themes/pirates/powder_monkey.tres"),
	preload("res://data/units/themes/pirates/ship_doctor.tres"),
	preload("res://data/units/themes/pirates/navigator.tres"),
	preload("res://data/units/themes/pirates/magical_sailor.tres"),
	preload("res://data/units/themes/pirates/pirate_doge.tres"),
	preload("res://data/units/themes/pirates/cannoneer.tres"),
	preload("res://data/units/themes/pirates/boatswain.tres"),
	preload("res://data/units/themes/pirates/mei_niang.tres"),
	preload("res://data/units/themes/pirates/ouyang_feng.tres"),
	preload("res://data/units/themes/pirates/siren.tres"),
	preload("res://data/units/themes/pirates/dongfang.tres"),
	preload("res://data/units/themes/pirates/captain.tres"),

	# Magical-Girls — 9 units (M51)
	preload("res://data/units/themes/magical_girls/cure_sparkle.tres"),
	preload("res://data/units/themes/magical_girls/cure_bloom.tres"),
	preload("res://data/units/themes/magical_girls/cure_aqua.tres"),
	preload("res://data/units/themes/magical_girls/cure_frost.tres"),
	preload("res://data/units/themes/magical_girls/cure_inferno.tres"),
	preload("res://data/units/themes/magical_girls/cure_muscle.tres"),
	preload("res://data/units/themes/magical_girls/cure_cyber.tres"),
	preload("res://data/units/themes/magical_girls/cure_heart.tres"),
	preload("res://data/units/themes/magical_girls/cure_eclipse.tres"),

	# Superhelden — 10 units (M52)
	preload("res://data/units/themes/superheroes/streamer_x.tres"),
	preload("res://data/units/themes/superheroes/dr_recovery.tres"),
	preload("res://data/units/themes/superheroes/inkblot.tres"),
	preload("res://data/units/themes/superheroes/knight_watch.tres"),
	preload("res://data/units/themes/superheroes/oma_garn.tres"),
	preload("res://data/units/themes/superheroes/blur.tres"),
	preload("res://data/units/themes/superheroes/plus_ultra.tres"),
	preload("res://data/units/themes/superheroes/tech_mogul.tres"),
	preload("res://data/units/themes/superheroes/mindbender.tres"),
	preload("res://data/units/themes/superheroes/apex.tres"),

	# Fahrzeuge — 12 units (M53)
	preload("res://data/units/themes/vehicles/e_scooter.tres"),
	preload("res://data/units/themes/vehicles/ambulance.tres"),
	preload("res://data/units/themes/vehicles/bumper_car.tres"),
	preload("res://data/units/themes/vehicles/police_car.tres"),
	preload("res://data/units/themes/vehicles/wizard_broom.tres"),
	preload("res://data/units/themes/vehicles/apache.tres"),
	preload("res://data/units/themes/vehicles/race_car.tres"),
	preload("res://data/units/themes/vehicles/fire_truck.tres"),
	preload("res://data/units/themes/vehicles/ice_cream_truck.tres"),
	preload("res://data/units/themes/vehicles/tank.tres"),
	preload("res://data/units/themes/vehicles/ufo.tres"),
	preload("res://data/units/themes/vehicles/drachen_bus.tres"),

	# Tiere — 10 units (M54)
	preload("res://data/units/themes/beasts/wolf.tres"),
	preload("res://data/units/themes/beasts/adler.tres"),
	preload("res://data/units/themes/beasts/spinne.tres"),
	preload("res://data/units/themes/beasts/krake.tres"),
	preload("res://data/units/themes/beasts/baer.tres"),
	preload("res://data/units/themes/beasts/schlange.tres"),
	preload("res://data/units/themes/beasts/tiger.tres"),
	preload("res://data/units/themes/beasts/elefant.tres"),
	preload("res://data/units/themes/beasts/skorpion.tres"),
	preload("res://data/units/themes/beasts/megalodon.tres"),

	# Memes — 9 units (M55)
	preload("res://data/units/themes/memes/npc.tres"),
	preload("res://data/units/themes/memes/doge.tres"),
	preload("res://data/units/themes/memes/trollface.tres"),
	preload("res://data/units/themes/memes/sad_pepe.tres"),
	preload("res://data/units/themes/memes/stonks_man.tres"),
	preload("res://data/units/themes/memes/karen.tres"),
	preload("res://data/units/themes/memes/this_is_fine.tres"),
	preload("res://data/units/themes/memes/gigachad.tres"),
	preload("res://data/units/themes/memes/nyan_cat.tres"),
]


# Returns the full active roster (134 Theme-Units, all 12 themes).
static func load_all() -> Array:
	return _ALL_UNITS.duplicate()
