class_name GhostSnapshot
extends Resource

const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

# Layout-Version des Snapshot-Dicts. Erhöhen wenn Felder geändert/entfernt werden.
# v2: GhostUnit.modifiers (run-permanent buffs) hinzugefügt.
# v3: display_name + prestige für EnemyInfo-Anzeige im PvP.
# v4: GhostUnit.modifiers von Array[{stat,value}] auf Dictionary{stat: int}
#     aggregiert (Snapshot-Size-Reduktion ~95% bei hochgelevelten Units).
const SCHEMA_VERSION: int = 4

# Spiel-Version. Snapshots mit abweichender game_version werden bei Empfang
# verworfen, da sich Balance/Roster geändert haben kann. Bei Balance-Patches
# manuell bumpen.
const GAME_VERSION: String = "0.1.0"

# -1 = synthetisch generiert (GhostGenerator-Fallback). Sonst Spieler-Run-ID.
@export var run_id: int = 0
@export var round: int = 1
@export var player_level: int = 1
@export var gold_remaining: int = 0
@export var board: Array[Resource] = []  # Array[GhostUnit]

# Anonyme ID des Spielers der diesen Snapshot erzeugt hat. Leer bei lokalen
# Snapshots aus Pre-Multiplayer-Zeit oder generierten Boards.
@export var player_id: String = ""

# Anzeigename (Username/display_name) — fürs EnemyInfo-Panel im PvP. Leer bei
# generierten Bot-Ghosts und Pre-v3-Snapshots.
@export var display_name: String = ""

# Prestige zum Zeitpunkt der Snapshot-Erzeugung. -1 bei generierten Bots /
# Pre-v3-Snapshots (UI zeigt dann "—").
@export var prestige: int = -1


func to_dict() -> Dictionary:
	var board_dicts: Array = []
	for gu in board:
		board_dicts.append(gu.to_dict())
	return {
		"schema_version": SCHEMA_VERSION,
		"game_version":   GAME_VERSION,
		"run_id":         run_id,
		"round":          round,
		"player_level":   player_level,
		"gold_remaining": gold_remaining,
		"player_id":      player_id,
		"display_name":   display_name,
		"prestige":       prestige,
		"board":          board_dicts,
	}


static func from_dict(d: Dictionary) -> GhostSnapshot:
	var s := GhostSnapshot.new()
	s.run_id = int(d.get("run_id", 0))
	s.round = int(d.get("round", 1))
	s.player_level = int(d.get("player_level", 1))
	s.gold_remaining = int(d.get("gold_remaining", 0))
	s.player_id = d.get("player_id", "")
	s.display_name = String(d.get("display_name", ""))
	s.prestige = int(d.get("prestige", -1))
	var board_raw = d.get("board", [])
	if board_raw is Array:
		for entry in board_raw:
			if entry is Dictionary:
				s.board.append(GhostUnit.from_dict(entry))
	return s


# Prüft Schema- und Game-Version. Empfänger sollten Snapshots nur via from_dict
# laden wenn diese Funktion true zurückgibt — sonst kann sich das Layout oder
# das Balance-Modell geändert haben.
static func is_compatible(d: Dictionary) -> bool:
	if not d.has("schema_version") or not d.has("game_version"):
		return false
	if int(d["schema_version"]) != SCHEMA_VERSION:
		return false
	if String(d["game_version"]) != GAME_VERSION:
		return false
	return true
