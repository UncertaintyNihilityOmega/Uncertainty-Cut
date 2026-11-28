# FACTS shared by several areas

- Engine: Godot 4.6.1 stable (`Godot_v4.6.1-stable_win64[_console].exe` on the Desktop; `--version`
  printed 4.6.1.stable.official.14d19694e; checked 2026-11-28).
- Perch-to-station-centre distance: edge 1.3–2 m + bridge 6.5–9 m + half platform 4–5 m ≈ 12–16 m
  (game/levels/level_gen.gd `_layout`; checked 2026-11-28).
- Station threat budget: `minf(2.0 + n * 0.32 + i * 0.6, 16)` (level_gen.gd `budget_for`).
- Stars: 3 = no heart lost, 2 = one lost, 1 = more (level.gd `_final_stats`). Seeds = kills + 5 × stars.
- Items are owned when `unlock_level <= best completed level + 1` (save.gd `owns`).
