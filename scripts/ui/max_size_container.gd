@tool
class_name MaxSizeContainer
extends Container

# Container der sein Kind responsive wachsen lässt — aber niemals über
# `max_size` hinaus. CSS-Äquivalent: `width: 100%; max-width: Xpx;`
#
# Verhalten:
#   • Verfügbarer Platz ≤ max_size → Kind füllt den ganzen Platz
#   • Verfügbarer Platz >  max_size → Kind bleibt bei max_size, zentriert
#
# `max_size.x` oder `.y` = 0 deaktiviert die jeweilige Achse (kein Max).

@export var max_size: Vector2 = Vector2(1100, 471):
	set(value):
		max_size = value
		queue_sort()

# 0.0 = links / oben, 0.5 = zentriert, 1.0 = rechts / unten.
# Steuert wo der Inhalt im verfügbaren Bereich sitzt, wenn er kleiner
# als der Container ist.
@export_range(0.0, 1.0, 0.01) var alignment_horizontal: float = 0.5:
	set(value):
		alignment_horizontal = value
		queue_sort()

@export_range(0.0, 1.0, 0.01) var alignment_vertical: float = 0.5:
	set(value):
		alignment_vertical = value
		queue_sort()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var w: float = minf(size.x, max_size.x) if max_size.x > 0.0 else size.x
		var h: float = minf(size.y, max_size.y) if max_size.y > 0.0 else size.y
		var x: float = (size.x - w) * alignment_horizontal
		var y: float = (size.y - h) * alignment_vertical
		for child in get_children():
			if child is Control and not (child as Control).top_level:
				fit_child_in_rect(child, Rect2(x, y, w, h))
