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
  - At meter ≥ 90: launch nothing, finish what is running, save state (docs/ROADMAP.md Now + commit), stop.
  - Weekly window (USER RULE 2026-11-30: "you can stop it at 99%"): launch only if the weekly meter is ≤ 97
    (an agent adds ~1–2 weekly points); at weekly ≥ 98 launch nothing, save state and stop before 99.
  - When the gate blocks: write "waiting for the reset at <time>" in docs/ROADMAP.md Now and end the run cleanly.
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

Manual sessions (when the user opens one by hand): Organizer at the root: "Project Organizer session. Read
docs/ORGANIZER.md and docs/ROADMAP.md and take the next step." In `game/content/<area>`: "<Area> Writer: WRITE
session for <Pn>. Follow CLAUDE.md." (FIX, REVIEW <Pa>-<Pd>, REVIEW FINAL, READER the same way.)

## Measured costs (runs 1–6)
- Sonnet WRITE: 110–215k agent tokens, 3–10 min, ≈ 6–8 points of the 5-hour window. FIX: 75–95k, 1–4 min, ≈ 4.
- Opus REVIEW: 130–250k tokens, 6–15 min, ≈ 10–12 points. Opus LEAD: ~185k, 10 min.
- A weekly point ≈ one Sonnet package; runs 1–6 used ~55 weekly points.

## Usage log (one line per launch / report; older runs summarised above)
`<date time> | <area step> | <model> | 5h <x>% wk <y>% | others: <running>`
- 2026-12-02 | run 7 start: docs rewrite, plan list 3 | opus | 5h 6% wk 1% | none
- 2026-12-02 | weapons WRITE P16 (sonnet) + worlds REVIEW P5-P9 (opus) | 5h ~8% wk ~2% | none before
- 2026-12-02 | weapons P16 done (sonnet, 121k tokens, 5 min) | 3 checks pass
- 2026-12-02 | weapons WRITE P17 (sonnet) | 5h 21% wk 3% | worlds REVIEW running
- 2026-12-02 | weapons P17 done (sonnet, 145k tokens, 9.6 min) | 3 checks pass
- 2026-12-02 | worlds REVIEW P5-P9 done (opus, 191k tokens, 16 min) | crimson lava, footings, backdrop rule
- 2026-12-02 | worlds WRITE P10 + enemies WRITE P9 (sonnet x2) + weapons REVIEW P14-P17 (opus) | 5h 40% wk 6% | none before
- 2026-12-02 | enemies P9 done (sonnet, 105k tokens, 2.6 min) | stilt check passes
- 2026-12-02 | Open World urban + footings (sonnet, game/world) | 5h ~50% | worlds P10, weapons REVIEW running
- 2026-12-02 | weapons REVIEW P14-P17 done (opus, 176k tokens, 14 min) | partly re-checked (engine broke mid-review)
- 2026-12-02 06:00 | gate: 5h 81% wk 11% | 2 agents running (worlds P10, OW urban); no more launches this window
- 2026-12-02 | worlds P10 done (sonnet, 179k tokens, 23 min) | urban check passes
- 2026-12-02 | Open World urban + footings done (sonnet, 217k tokens, 32 min) | full check 73/73 after Organizer fixes
- 2026-12-02 13:15 | run 8 start | opus | 5h 1% wk 13% | none
- 2026-12-02 13:40 | weapons WRITE P18 + enemies WRITE P5 (sonnet x2) + worlds REVIEW P10 + LEAD volcano/clockwork (opus) | 5h 6% wk 14% | none before
- 2026-12-02 | enemies P5 done (sonnet, 162k, 9 min) | weapons P18 done (sonnet, 156k, 11 min) | worlds REVIEW P10 + LEAD done (opus, 207k, 10 min)
- 2026-12-02 | weapons WRITE P19 + worlds WRITE P11 (sonnet x2) | 5h 33% wk 17% | none before
- 2026-12-02 | weapons P19 done (sonnet, 161k, 6.5 min) | weapons WRITE P20 (sonnet) | 5h 47% wk 19% | worlds P11 running
- 2026-12-02 | worlds P11 done (sonnet, 246k, 15 min) | 20/20 worlds checks
- 2026-12-02 | weapons P20 done (sonnet, 192k, 10 min) | area 30/31: beehive Swarm flaky only in full-area order
- 2026-12-02 | weapons WRITE P21 (sonnet) | 5h 65% wk 22% | none running
- 2026-12-02 | weapons P21 done (sonnet, 197k, 10 min) | area 30/31 (beehive order flake)
- 2026-12-02 | weapons REVIEW P18-P21 (opus) | 5h 73% wk 22% | none running; last launch of this window
- 2026-12-02 | weapons REVIEW P18-P21 done (opus, 214k, 18 min) | area 30/30
- 2026-12-02 ~14:50 | gate: 5h 85% wk 24% | no agents running; run 8 stops (resets 18:10 local)
