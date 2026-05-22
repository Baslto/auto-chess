class_name EventContext
extends RefCounted

# Schicht-1 holder for manager references used by EventHandler.execute (M61).
# Schicht-1 code may not preload or autoload Schicht-2 nodes, but it can hold
# references passed in as parameters. Production code populates this from the
# `/root/...` autoloads in EventController; tests construct a context with
# locally-instantiated GoldManager / LevelManager / etc.

var gold_manager: Object = null      # GoldManager: must implement add(int)
var level_manager: Object = null     # LevelManager: must implement add_xp(int)
var shop_controller: Object = null   # ShopController: open_for_event(RolledEvent)
var pve_controller: Object = null    # ExtraPveController: start(RolledEvent)
var run_modifier_manager: Object = null  # For gold_interest_doubler-style modifiers
