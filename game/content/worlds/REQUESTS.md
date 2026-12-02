# REQUESTS (worlds)


## Organizer edits (v0.1, 2026-11-28, user request)
- EncounterDef: `description` (shown in the Library); every encounter unit got one sentence.

## REVIEW P5-P9 (2026-12-02)
- game/tools/check.gd `_check_floor`: skips flyers only when `st.robots[0].flying`; since robot.gd (2026-12-02
  08:33) spawns flyers higher, every mixed group with a flyer after index 0 fails "no floor under". Skip per
  robot instead: `for r in st.robots: if r.flying: continue`.
- [x] (Organizer 2026-12-02) greenhouse sets st.data.indoor before spawning, so Station.spawn_robot leaves its flyers under the glass (flyers elsewhere spawn 1.5 m above the island top).
