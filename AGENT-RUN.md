# AGENT-RUN — how agent runs work here

No scheduled tasks (user decision). A run happens inside a live Organizer session: the Organizer
launches background agents with the Agent tool and handles their reports.

## Limits (the one home of these numbers)
- At most **2 Sonnet Writers** (WRITE / FIX / READER) and **1 Opus Specialist** (REVIEW) at a time.
- Two Writers never work in the same area at the same time (shared plan/status files).
- Usage gate (USER RULE 2026-11-28: keep working as long as the 5-hour window never reaches 100%).
  Read `get_usage` before every launch and before every heavy Organizer step. Projected =
  meter + cost of the new agent + 6 for each agent still running. Costs measured here: Sonnet WRITE/FIX
  ≈ 8, Opus REVIEW ≈ 12, Organizer engine step ≈ 2–4.
  - Launch only if projected ≤ 92 (keeps an 8-point margin below 100 for the Organizer's own
    checks, commits and the end-of-run save).
  - At meter ≥ 90: launch nothing, finish what is running, save state (ROADMAP Now + commit), stop.
  - Weekly window (USER RULE 2026-11-30: "you can stop it at 99%"): launch only if the weekly meter is ≤ 97
    (an agent adds ~1–2 weekly points); at weekly ≥ 98 launch nothing, save state and stop before 99.
  - When the gate blocks: write "waiting for the reset at <time>" in ROADMAP Now and end the run cleanly.
- Reviews: the kit refuses `claim` when 8 packages wait for review; the Organizer starts a REVIEW after
  every 4 written packages of an area.

## Lock
`.run/run.lock` = `{"session", "beat", "id"}` (git-ignored). Live if `beat` < 90 min old. A new
Organizer session that finds a live lock asks the user before doing anything.

## Prompt templates
Common block (every agent):
```
You are a <ROLE> agent for the Uncertainty Cut Godot project. Your area folder is
<ABS>/game/content/<area>. Read <area>/CLAUDE.md first and follow it exactly. Work only inside that
folder (you may read game/core and game/levels for the API). Never run git, never start subagents or
background processes, bundle tool calls, keep tool output short. Save each file as soon as it is
written. Run commands from the area folder: node kit/kit.mjs <cmd>.
```
Writer:
```
1. node kit/kit.mjs claim <Pn>. If it fails, report the message and stop.
2. Read BRIEF.md (follow every rule), the gold unit(s) named in BRIEF.md, and packages/<Pn>.md.
3. Write each unit in full at the gold unit's depth, then its checks/<id>.gd; node kit/kit.mjs check
   <id> must pass (0 FAIL, 0 ENGINE). Touch only <Pn>'s files.
4. Add your notes under "## Writer's notes" in packages/<Pn>.md (choices, DATA numbers, anything not done).
5. node kit/kit.mjs done "WRITE <Pn>" "<units; notes for the reviewer>".
Reply in at most 6 lines: units with check results and DATA numbers, anything left undone.
```
Specialist (review):
```
REVIEW of <Pa>-<Pd>: follow the REVIEW step in CLAUDE.md. Fix serious problems directly (bugs,
balance outside BRIEF.md's table, broken checks); list the rest in REVIEW.md; turn any problem seen
twice into a rule in BRIEF.md. Then node kit/kit.mjs done "REVIEW <Pa>-<Pd>" "<summary>".
Reply in at most 8 lines.
```

## Usage log (one line per launch / report)
`<date time> | <area step> | <model> | 5h <x>% wk <y>% | others: <running>`
- 2026-11-28 11:10 | Organizer engine + gold + LEAD | opus | 5h 2%→~30% wk 45%→~48% | none
- 2026-11-28 13:20 | weapons WRITE P1 + enemies WRITE P1 | sonnet x2 | 5h 27% wk 48% | none
- 2026-11-28 | weapons P1 done ~4 pts, enemies P1 done | sonnet | 5h 36% | 1 running
- 2026-11-28 | worlds P1, weapons P2, enemies P2, worlds P2, weapons P3, weapons P4 done | sonnet | 5h 43%→61% | 1–2 running
- 2026-11-28 | weapons REVIEW P1–P4 (opus) + enemies WRITE P3 (sonnet) launched | 5h 61% wk 52% | none before
- Measured: Sonnet WRITE ≈ 110–160k agent tokens, 3–7 min, ≈ 6–8 points of the 5-hour window each.
- 2026-11-28 | enemies P3 done; weapons REVIEW P1-P4 done (opus, 159k tokens, 9 min, ~10 pts) | 5h 76% wk 54% | run ended
- 2026-11-28 | enemies P4 done (~4 pts); worlds WRITE P3 launched | sonnet | 5h 82% wk 55% | none
- 2026-11-28 | worlds P3 done | sonnet | 5h 86% wk 56% | run ended (gate: 86+8 > 92)
- 2026-11-28 | v0.3 slicer (core/slicer.gd + tools/slicer_test.gd) | opus agent | 5h 36%→~45% | 196k tokens, 20 min
- 2026-11-28 | run 2: Organizer v0.1–v0.4 + Opus slicer agent | 5h 2%→51% wk 56%→62% | ended for user feedback
- 2026-11-28 | weapons FIX P1-P4 | sonnet | 5h 72% wk 65% | none
- 2026-11-28 | weapons FIX P1-P4 done (92k tokens, 4 min) | sonnet | 5h ~80% | none
- 2026-11-28 | weapons WRITE P5 | sonnet | 5h 79% wk 66% | none
- 2026-11-28 | weapons P5 done (113k tokens, 3 min) | sonnet | run 3 ended | none
- 2026-11-28 | worlds WRITE P4 | sonnet | 5h 83% wk 67% | none (last launch of the window)
- 2026-11-28 | worlds P4 done (124k tokens, 4.5 min) | sonnet | run 3 ended | none
- 2026-11-29 03:55 | run 4: weapons WRITE P6 (sonnet) + enemies REVIEW P1-P4 (opus) | 5h 28% wk 71% | none before
- 2026-11-29 | enemies REVIEW P1-P4 done (opus, 127k tokens, 5.6 min) | 5h ~36% | P6 running
- 2026-11-29 | weapons P6 done (sonnet, 146k tokens, 7 min) | P7 next
- 2026-11-29 04:10 | weapons WRITE P7 + enemies FIX P1-P4 | sonnet x2 | 5h 40% wk 73% | none before
- 2026-11-29 | enemies FIX P1-P4 done (sonnet, 87k tokens, 2 min) | P7 running
- 2026-11-29 04:20 | worlds REVIEW P1-P4 | opus | 5h ~45% wk ~74% | P7 running
- 2026-11-29 | worlds REVIEW P1-P4 done (opus, 141k tokens, 6 min) | P7 running
- 2026-11-29 | weapons P7 done (sonnet, 163k tokens, 10.6 min) | 5h 55% wk 75%
- 2026-11-29 04:35 | weapons WRITE P8 | sonnet | 5h ~56% wk 75% | none
- 2026-11-29 | weapons P8 done (sonnet, 193k tokens, 9.4 min; Organizer fixed the melee checker) | next REVIEW P5-P8
- 2026-11-29 05:20 | weapons REVIEW P5-P8 | opus | 5h 66% wk 76% | none
- 2026-11-29 | weapons REVIEW P5-P8 done (opus, 170k tokens, 8 min) |
- 2026-11-29 05:35 | weapons WRITE P9 | sonnet | 5h 74% wk 77% | none (last launch of this window: 74+10 = 84)
- 2026-11-29 | weapons P9 done (sonnet, 198k tokens, 10 min) |
- 2026-11-29 05:50 | weapons FIX P5-P8 | sonnet | 5h 82% wk 78% | none (last launch: 82+8 = 90)
- 2026-11-29 | weapons FIX P5-P8 done (sonnet, 85k tokens, 1.7 min) | 5h 84% wk 79%
- 2026-11-29 | run 4 ended at the usage gate (P10 would project 94 > 92) | 5h 84% wk 79%
- 2026-11-29 23:35 | run 5: worlds FIX P1-P4 | sonnet | 5h ~9% wk 80% | none
- 2026-11-29 | worlds FIX P1-P4 done (sonnet, 76k tokens, 0.7 min) |
- 2026-11-30 00:20 | weapons LEAD v0.6 (3-layer skills, Solar Spear, kunai gold) | opus | 5h 34% wk 83% | none
- 2026-11-30 | weapons LEAD v0.6 done (opus, 184k tokens, 10 min); skill table approved by the Organizer (user asleep) |
- 2026-11-30 00:55 | weapons WRITE P10 (chakram, magnet) + worlds WRITE P9 (cherry, crimson) | sonnet x2 | 5h 54% wk 86% | none
- 2026-11-30 | worlds P9 done (sonnet, 131k tokens, 5.8 min) |
- 2026-11-30 01:25 | worlds WRITE P6 (urban) | sonnet | 5h 68% wk 88% | weapons P10 running
- 2026-11-30 | weapons P10 done (sonnet) |
- 2026-11-30 01:40 | weapons WRITE P11 | sonnet | 5h 73% wk 88% | worlds P6 running (last launch of this window: 73+8+6 = 87)
- 2026-11-30 | worlds P6 done (sonnet) |
- 2026-11-30 | weapons P11 done (sonnet, 151k tokens, 6.3 min) |
- 2026-11-30 01:55 | weapons WRITE P12 | sonnet | 5h 81% wk 89% | none (last launch: 81+8 = 89)
- 2026-11-30 | weapons P12 done (sonnet, 180k tokens, 8.5 min) | run 5 ended at the usage gate
- 2026-11-30 08:20 | run 6: Organizer playtest fixes (save, hand, seed, blue screen, Mk leak, robot LOD) | opus | 5h 2%→7% wk 91% | none
- 2026-11-30 08:25 | weapons WRITE P13 + worlds WRITE P5 | sonnet x2 | 5h 7% wk 91% | none before
- 2026-11-30 | weapons P13 done (sonnet, 168k tokens, 6.2 min) | 21 weapons checks pass
- 2026-11-30 | worlds P5 done (sonnet, 165k tokens, 8.3 min) | 17 worlds checks pass
- 2026-11-30 08:50 | weapons REVIEW P9-P13 (opus) + worlds WRITE P7 (sonnet) | 5h 20% wk 93% | none before (weekly gate now 97/99, user)
- 2026-11-30 | worlds P7 done (sonnet, 114k tokens, 2.7 min) | reef check passes
- 2026-11-30 09:05 | worlds WRITE P8 | sonnet | 5h 30% wk 94% | weapons REVIEW running
- 2026-11-30 | worlds P8 done (sonnet, 123k tokens, 4.4 min) | foundry check passes
- 2026-11-30 | weapons REVIEW P9-P13 done (opus, 249k tokens, 15 min) |
- 2026-11-30 09:50 | weapons WRITE P14 | sonnet | 5h 44% wk 96% | none before (last launch: weekly gate 97)
- 2026-11-30 | weapons P14 done (sonnet, 115k tokens, 2.6 min) | 21 weapons checks pass
- 2026-11-30 10:00 | weapons WRITE P15 | sonnet | 5h 48% wk 97% | none before (last launch of run 6)
- 2026-11-30 | weapons P15 done (sonnet, 215k tokens, 9.9 min) | 24 weapons checks pass | run 6 ended (weekly gate)
