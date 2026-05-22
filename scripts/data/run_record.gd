class_name RunRecord
extends Resource

const GhostUnit := preload("res://scripts/data/ghost_unit.gd")

# Layout-Version des Record-Dicts. Erhöhen wenn Felder geändert/entfernt werden.
const SCHEMA_VERSION: int = 1

# Spiel-Version. Records mit abweichender game_version werden bei Empfang
# verworfen (Balance-Patch oder Roster-Änderung). Wert spiegelt
# GhostSnapshot.GAME_VERSION — manuell synchron halten.
const GAME_VERSION: String = "0.1.0"


@export var player_id: String = ""
@export var run_id: int = 0
@export var final_round: int = 0
@export var result: String = ""            # "victory" | "defeat"
@export var wins: int = 0
@export var player_level: int = 1
@export var gold_remaining: int = 0
@export var prestige: int = 0
@export var final_board: Array[Resource] = []   # Array[GhostUnit]

# Server-managed Metadaten. Nicht im to_dict-Output (Client setzt das nie),
# wird aber aus PB-Responses ausgelesen für UI-Anzeige (Datum, Detail-View).
@export var pb_id: String = ""
@export var created_iso: String = ""


func to_dict() -> Dictionary:
	var board_dicts: Array = []
	for gu in final_board:
		board_dicts.append(gu.to_dict())
	return {
		"schema_version": SCHEMA_VERSION,
		"game_version":   GAME_VERSION,
		"player_id":      player_id,
		"run_id":         run_id,
		"final_round":    final_round,
		"result":         result,
		"wins":           wins,
		"player_level":   player_level,
		"gold_remaining": gold_remaining,
		"prestige":       prestige,
		"final_board":    board_dicts,
	}


static func from_dict(d: Dictionary) -> RunRecord:
	var r := RunRecord.new()
	r.player_id = String(d.get("player_id", ""))
	r.run_id = int(d.get("run_id", 0))
	r.final_round = int(d.get("final_round", 0))
	r.result = String(d.get("result", ""))
	r.wins = int(d.get("wins", 0))
	r.player_level = int(d.get("player_level", 1))
	r.gold_remaining = int(d.get("gold_remaining", 0))
	r.prestige = int(d.get("prestige", 0))
	var board_raw = d.get("final_board", [])
	if board_raw is Array:
		for entry in board_raw:
			if entry is Dictionary:
				r.final_board.append(GhostUnit.from_dict(entry))
	# Server-Metadaten — bei Client-erzeugten Records leer.
	r.pb_id = String(d.get("id", ""))
	r.created_iso = String(d.get("created", ""))
	return r


# Prüft Schema- und Game-Version. Empfänger sollten Records nur via from_dict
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
