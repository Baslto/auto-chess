# Grid Design

## Tile sizes
- `CELL_W = 148`, `CELL_H = 140`, `GAP = 4`
- Grid: 7 columns × 3 rows per team

## Empty tile appearance
| Team   | Background                    | Border          |
|--------|-------------------------------|-----------------|
| Enemy  | `rgba(200,50,50, 0.03)`       | `#3a2020` solid 1px |
| Player | `rgba(50,100,200, 0.03)`      | `#20203a` solid 1px |

Frontline rows (enemy row 2, player row 0) use alpha `0.05` instead of `0.03`.

Note: Godot StyleBoxFlat has no dashed border — low-alpha solid approximates the design intent.

## Occupied tile
Tile background → transparent. The mounted SmallUnitCard covers the cell.

## SmallUnitCard borders (occupied state)
- **Rarity border**: 2px solid, `rarity_border_color()` at alpha 0.5.
- **Team shadow**: `shadow_size=8`, `shadow_offset=(0,4)`.
  - Enemy: `rgba(220,60,60, 0.15)`
  - Player: `rgba(60,140,220, 0.15)`

## Team labels (HUD, not on tiles)
"▲ ENEMY" in `#c05050`, "7 × 4" center in `#444444`, "PLAYER ▼" in `#4a90d9`.
These are Labels added dynamically from `main_screen.gd`.
