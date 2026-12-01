# Performance tracking (parked)

Performance monitor of the game, moved out of the `godot` folder on 2026-12-01 so it is not part of the build.

The four `_engine_track_*` hooks in `performance_monitor.gd` (per node timing, deferred calls, frame time breakdown) need a custom engine build. Stock Godot has no such calls, so the frame breakdown stayed 0 and the waterfall only showed manual `PerformanceArea` entries.

## Files

| File                                   | What                                                      |
|----------------------------------------|-----------------------------------------------------------|
| `performance_monitor.gd`               | Autoload `PerformanceMonitor`                             |
| `performance_area.gd`                  | `PerformanceArea`, times a scope from creation to release |
| `performance_display.gd`               | `Node2D` that draws the monitor                           |
| `performance_stats_panel.tscn/.gd`     | Stats text panel of the developer overlay                 |
| `performance_waterfall_panel.tscn/.gd` | Waterfall panel of the developer overlay                  |

Still in `godot/omg-lib/PerformanceMonitor/`: the data classes and `PerformanceMonitor_ViewControl`. The view control calls the `PerformanceMonitor` autoload.

## Bringing it back

1. Move the files to `godot/Features/PerformanceMonitor/`. The scenes expect their scripts there.
2. Autoload in `project.godot`: `PerformanceMonitor="*res://Features/PerformanceMonitor/performance_monitor.gd"`
3. `Scenes/main.gd`: in `_ready` `PerformanceMonitor.add_waterfall_anchor(self, "Main->", 2, 100)`, in `_process` first `PerformanceMonitor.next_frame()`, then `var _pa1 = PerformanceArea.new( "MainProcess" )`.
4. `Scenes/game.gd`: in `_ready` `PerformanceMonitor.add_waterfall_anchor(%GameNode2D, "Game->", 4, 100)`.
5. `Scenes/game_manager.gd`: `PerformanceMonitor.reset_worst_frame()` when entering `Game.State.SWIMMING`.
6. `PerformanceArea.new( name )` at the start of the scopes to time. Removed ones: `ProcessFishAttraction` and `Collect` in `Scenes/pickup_manager.gd`, `ZoneSpawning` in `Scripts/zone_manager.gd`.
7. `Scenes/main.tscn`: `CanvasLayer` named `Performance` under `UI` (hidden, offset 100/100, follows the viewport) with a `Node2D` child using `performance_display.gd`.
8. Developer overlay (`Dialogs/DeveloperOverlay/developer_overlay_dialog.tscn`): stats panel as last child of `MarginContainer/HBoxContainer`, waterfall panel as first child of `MarginContainer/HBoxContainer2`.
