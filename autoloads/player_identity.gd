extends Node

# Persistente Spieler-Identität (D4 User-Login).
# Speichert username + password in `user://profile.cfg` für Auto-Login.
# Vorgänger-Version generierte UUIDs anonym; jetzt wird der Spieler einmal
# registriert. Profile aus der UUID-Ära werden ignoriert — der Spieler legt
# beim ersten Start nach dem Update neue Credentials an.
#
# Passwort liegt lokal in Klartext. Akzeptabel für ein Singleplayer-fokus
# Spiel mit optionalem Multiplayer-Hosting, nicht enterprise-grade.

const _DEFAULT_PATH: String = "user://profile.cfg"

# Mutable für Tests, die einen isolierten Profil-Pfad brauchen.
var config_path: String = _DEFAULT_PATH

var username: String = ""
var password: String = ""

# Konstanten für UI-Validierung. Spiegeln die PocketBase-Constraints
# (username darf nur [A-Za-z0-9_], length 3..150).
const MIN_USERNAME_LEN: int = 3
const MAX_USERNAME_LEN: int = 150
const MIN_PASSWORD_LEN: int = 6


func _ready() -> void:
	load_or_create()


func load_or_create() -> void:
	var cfg := ConfigFile.new()
	var err: int = cfg.load(config_path)
	if err != OK:
		# Frische Installation oder kaputte Datei — leer lassen, Login-Flow übernimmt.
		return
	if cfg.has_section_key("auth", "username") and cfg.has_section_key("auth", "password"):
		username = String(cfg.get_value("auth", "username", ""))
		password = String(cfg.get_value("auth", "password", ""))


func has_credentials() -> bool:
	return username != "" and password != ""


func save_credentials(uname: String, pwd: String) -> void:
	username = uname
	password = pwd
	var cfg := ConfigFile.new()
	# Vorhandene Datei laden, damit wir zukünftige Felder nicht überschreiben.
	cfg.load(config_path)
	cfg.set_value("auth", "username", username)
	cfg.set_value("auth", "password", password)
	cfg.save(config_path)


func clear_credentials() -> void:
	username = ""
	password = ""
	var cfg := ConfigFile.new()
	cfg.load(config_path)
	cfg.erase_section_key("auth", "username")
	cfg.erase_section_key("auth", "password")
	cfg.save(config_path)


# Read-only Aliase. Andere Module verwenden weiter `player_id` / `display_name`
# für nicht-auth-bezogene Zwecke (z.B. snapshot-Labels). Beide spiegeln den
# Username.
var player_id: String:
	get: return username
var display_name: String:
	get: return username


# UI-Validierung — gibt leeren String bei OK zurück, sonst Fehlermeldung.
static func validate_username(name: String) -> String:
	if name.length() < MIN_USERNAME_LEN:
		return "Username muss mindestens %d Zeichen haben" % MIN_USERNAME_LEN
	if name.length() > MAX_USERNAME_LEN:
		return "Username darf höchstens %d Zeichen haben" % MAX_USERNAME_LEN
	for c in name:
		var ok: bool = (c >= "A" and c <= "Z") or (c >= "a" and c <= "z") \
				or (c >= "0" and c <= "9") or c == "_"
		if not ok:
			return "Nur Buchstaben, Zahlen und _ erlaubt"
	return ""


static func validate_password(pwd: String) -> String:
	if pwd.length() < MIN_PASSWORD_LEN:
		return "Passwort muss mindestens %d Zeichen haben" % MIN_PASSWORD_LEN
	return ""
