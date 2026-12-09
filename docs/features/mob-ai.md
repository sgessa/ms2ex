# Mob AI: aggro, chase & attack

Status: partial. Mobs acquire targets by proximity and on being hit, chase
the engaged player over the navmesh, stop inside attack range, and cast
their first skill entry against the target (with real damage). Out of
battle they follow their weighted idle routines — standing, bore emotes,
and wander legs around the spawn point. Not yet implemented: multiple
skill entries / rotation, attack-prism target resolution, on-hit effects,
and the client's AI scripts.

## How it works

### State

Each mob (`Types.FieldNpc`) carries `battle` — nil while idle, a map while
engaged: `target_id` (character id), `target_object_id` (player object id
for packets), `stop_range`, and the chase path state (`path`, `path_index`,
`goal`, `next_repath_at`, `last_move_at`). The next proximity-scan deadline
lives on the npc root (`next_target_scan_at`).

The battle update runs from the field tick (`Managers.Field.Npc.tick`, every
15ms): `Battle.tick/3` validates and drives engaged mobs, and scans for a
new target when idle. Friendly npcs (`type: :npc`) never engage.

### Target acquisition & retention

- scan cadence: every 500ms per idle mob
- candidates: every player on the field with a live synced position
  (`state.players` ∩ `state.player_positions`)
- acquisition band: metadata `distance.sight` radius (full 3D distance)
  with the `sight_height_up` / `sight_height_down` vertical band (the lower
  edge carries a +10 slack); closest candidate wins
- retention band: the wider `last_sight_radius` / `last_sight_height_up`
  / `last_sight_height_down`; the target is dropped the moment it leaves
  the field, escapes the band, or the mob itself is dragged more than
  `last_sight_radius` from its spawn point (the leash — no dedicated
  leash field exists in the data, so the give-up radius doubles as the
  leash; bosses with huge last-sight effectively never leash)
- dead targets are dropped at once: a player with a tombstone on the
  field is removed from the mob's target and is invisible to the scan,
  so aggro resets on death — the mob stops attacking and walks home
  (when displaced), re-aggroing only by being attacked or by a later
  scan after arriving home. As a boundary guard, the character manager
  refuses mob hits on a dead character, so a swing that was already in
  flight when its target died applies nothing
- hit-aggro: damaging a mob engages the attacker immediately
  (`Battle.aggro/3`, called from `Managers.Field.Npc.damage/4`) instead of
  waiting for the next scan. Because ranged pulls start outside the
  last-sight band, a hit-aggroed mob holds its attacker for at least 5
  seconds before the band drop applies
- sight radii are per-mob data and often small (many field mobs sit at
  400-900 units ≈ 4-9m); a mob engaged while already inside `stop_range`
  only turns to face the player, so without mob attacks an aggroed mob
  can be easy to miss until it closes distance

### Chase

While engaged and outside `stop_range`, the mob keeps a navmesh path to the
target's live position and walks it:

- a mob with no locomotion speed at all (both `action.walk_speed` and
  `action.run_speed` zero — rooted mobs like the Nepenthus plants) cannot
  pursue: it stands its ground, rises into its combat idle, and only
  strikes when the target comes within reach. Walk-only mobs (run speed
  zero, walk speed positive) chase at their walk gait

- paths come from `Navigation.find_path/3` (below); the mob runs at its
  metadata `action.run_speed` (units/second) with velocity broadcast through
  ControlNpc so the client interpolates
- re-path when the path is exhausted, the target drifted more than 150
  units from the pathed goal, or 500ms elapsed since the last path. An
  exhausted path is extended in the same tick so the run never stutters
  into a stand mid-chase (a stand tick restarts the client's walk
  animation and drops interpolation, which reads as flicker and
  micro-teleports); velocity carries across path corners for the same
  reason
- movement snaps onto the navmesh surface every step (`snap_to_floor`); a
  mid-step with no walkable surface holds position (velocity dropped so the
  mob reads as standing). Patrols differ: each leg follows the route
  resolved over the mesh, whose segments already ride the surface
- inside `stop_range` the mob stands and faces its target
- no walkable route (target on another navmesh island, or the map has no
  mesh): the mob holds position and re-tries on the re-path cadence. A
  continuously unreachable target is dropped after ~4s of failed re-paths
  and the mob walks home — so perching on a ledge or island-hopping shakes
  aggro instead of freezing the mob in place. Range checks (sight,
  retention, stop range) are full 3D distances, so height counts: a mob
  directly below an unreachable ledge does not consider itself in range

`stop_range` is the mob's first skill entry's attack `range.distance`
(resolved through `Storage.Skills`), falling back to capsule radius + 80
(melee contact) for mobs without usable attack metadata.

### Cast cycle

A mob standing inside `stop_range` swings on cooldown: it pins itself in
place facing the target. A swing whose motions cannot all play on the
model's rig is cancelled before it starts, rather than landing damage
with no animation. Each motion's playback length (time divided by its
`sequence_speed`; fixed 1s stand-in without animation timing) drives the
swing's timing: the hit lands at the firing motion's keyframe and the
mob stays occupied until the whole playback ends. The firing attack is
chosen among the attacks that deal damage (`damage.count > 0` — a windup
motion's own attack carries none, and letting it resolve the swing would
end the swing before its striking motion ever plays): the first
projectile-carrying one of those (later motions often fire the actual
shot while earlier ones are pure windups), else the first of them; the
hit lands at that attack's animation keyframe
(resolved from the attack's `point` name against the sequence's keyframe
times, 40% of the motion's playback as the stand-in) and the swing
resolves against the attack's hit volume: every player standing inside
it takes the hit, up to the attack's target count — boxes and frustums
project along the aim the caster holds at the release (its turn toward
the target's live position — the same aim the cast gate tested, so a
target that moves through the windup stays inside the lane it entered),
cylinders reach in every
direction. A swing only starts when the aggro target stands inside the
volume as the cast will orient it (facing them); an empty volume at the
keyframe — the target escaped the swing's reach during the windup —
whiffs silently: no victim, no damage, and the target-less release
record draws no seed (the client has no aim source for it). The
swing owns the mob until its playback ends: the next swing starts only
after both the playback and the 750ms cooldown floor elapse, and the
firing motion's animation is held through the resolve until the playback
ends, then settles into Attack_Idle_A (fallback Idle_A).

The firing attack's on-hit effect entries ride the hit: splash entries
detonate as cubes around the landing point, the rest attach directly to
whoever their skill target resolves to (the victim for hostile hits, the
mob itself for on-hit self-buffs) as buffs — the client renders what the
effect carries (a `stun` property locks the victim for the buff's
window). Entries keyed to the damage landing fire only when the hit
actually dealt damage, and an entry's buff-presence condition (on the
owner, caster or target) gates the attachment against the victim's live
buffs.

A swing is presented on two channels: a skill-use record initiates the
cast (the client's skill system owns the playback — later motions are
announced with their own skill-use records at each motion boundary, and
the client pairs the resolving damage by the cast uid), while exactly
ONE control broadcast carries the cast start — the first motion's
sequence, the skill actor state (PcSkill, 16), the faced rotation and a
zeroed velocity. The control stream then stays SILENT for the whole
playback (the client re-applies the sequence on every control it
receives, so any mid-swing broadcast restarts a one-shot animation on
its first frame); the settle into Attack_Idle_A is the next control
after the swing completes. Between swings the control announces the
mob's real activity — walk while moving, idle otherwise — and every
broadcast bumps the sequence counter: a hit flinch displaces the
client's running sequence instance, and only a fresh counter recovers
the model.

A hit from the mob's current target does not disturb the running swing
or chase (it only extends the engagement hold); a hit from a different
attacker takes the battle over.

Damage records carry the position the hit landed at (a projectile's
record anchors its explosion visual at the landing point, not the
shooter), and target records carry the firing motion and attack point
indices alongside the skill id. One cast uid threads through the whole
swing — the skill-use that starts it, the launch records, and the
damage that resolves it — because the client pairs them by that id: a
skill whose damage never carries its uid never closes and the actor
stays locked in the skill (its idle and walk stop playing). Each later
motion is announced once, at its boundary, under its own id (cast uid
plus motion point) — the boundary stays consumed once announced, so the
record never repeats. A cast's record ids derive from the mob's id plus
the cast's tick, so they never repeat across re-engagements either —
the counter a battle carries resets on every re-engage, and the client
drops a skill-use whose id it has already seen.

When the firing attack carries a magic path, the hit reaches clients as
a SkillDamage target record first (one record per victim, before the
damage numbers): that is what spawns the projectile visual.
The record's direction is the world unit shot direction toward the
victim at release — the client derives the seed's whole flight from it:
its aim point starts on that line (launch point plus direction over the
path's distance), and the seed steers toward its aim point every frame.
The record's uid (2 + the victim's index within the swing) is the key
the client files the seed's flight model under; the damage record
repeats the cast's uid and that record uid as its first two longs, which
is the client's destroy key — that is what kills the seed when its hit
lands instead of letting it fly on to the line's end. The record's tick
anchors at the cast's start, like the skill-use's: the client gates a
seed's first frame on its own clock reaching that tick, so a
resolve-time tick leaves the seed waiting whenever the client-server
clock sync lag beats the packet's transit — the windup's whole span is
the margin.

What the record's target id decides is whether that aim point keeps
moving: a named target keeps re-aiming at that actor's live position
while the path's traceTargetDuration lets it (an absent value traces
indefinitely), and a zero target leaves the aim point frozen on the
launch line — a straight, dodgeable shot. The path's lookAtType only
pitches the projectile model, never the steering.

ms2ex releases every shot unanchored except arrows: an attack whose
`arrow.overlap` is set carries its victim in the record (the client
renders the arrow chasing onto them) and its damage lands when the
flight timer elapses — the field lands the impact when it arrives,
whiffed only if the victim left the field or the attack's reach.
Every other shot releases with target zero and the field simulates the
flight per tick along the record's launch line. The damage lands only
when the flight actually reaches the victim's live position (impact
radius 40, tested against the whole movement step so fast shots cannot
tunnel through a body between ticks), so sidestepping the line dodges
the shot; a flight that covers
its max distance without colliding despawns harmlessly — but still
detonates its on-hit effects where it lands.

Some attacks carry no direct damage at all (rate 0) and deliver it
through on-hit effect skills instead: the goblin's thrown bomb flies as
a fixed-line projectile dealing nothing, and the real damage is its
explosion skill (rate 0.8, a cube at the landing point). When a hit
lands — instant, aimed timer, or straight-line collision — the field
schedules each on-hit effect skill after its splash delay (the bomb's
telegraph beat, 1500ms) and then resolves the effect skill's attack
against every player standing in its cube at the landing point, each
victim's damage broadcast carrying the effect skill's id (that is what
puts the damage number on screen). A dodged bomb still detonates where
it lands; only players inside the cube take the hit.

- swing animations ride the control stream, but the control goes out
  exactly once per swing: the cast start pins the first motion's
  sequence in a single control, and the stream stays SILENT for the
  whole playback (windup, hit, recovery). The client re-applies the
  sequence on every control it receives, so any mid-swing broadcast —
  periodic anchor, re-facing, motion hand-off — restarts a one-shot
  sequence on its first frame (looping walks hide the restarts; swings
  freeze mid-pose). The settle into the combat idle is the next control
  after the playback ends
- the control's sequence counter only moves when the broadcast sequence
  changes: the client re-applies the sequence on every counter change, so
  bumping it on each periodic (30ms) control restarts the model's
  animation over and over — one-shot swings freeze on their first frame
  while the fight continues around the statue (looping walks hide it)
- every non-moving branch (stand, cast start, windup, resolve) touches
  the battle's `last_move_at`, so the first chase step after a cast
  integrates exactly the real elapsed time — without this, the step
  clamp turns the post-cast resume into a clamped 2-tick lurch (reads
  as the mob teleporting / moving very fast after every swing)
- animation changes during stands request a control send (swing →
  combat-idle), so the client sees the settle instead of looping the
  swing through the whole cooldown
- the hit flows to the field as an event; `Npc.tick` applies it through
  the character manager (`{:mob_hit, params}`), where the damage is
  computed against the character's own defenses (rate × mob physical
  attack × resistance factor ÷ defense × 4, mirroring the player→mob
  pipeline) — funneling death, regen deferral and the stat broadcast
  through the normal paths — and the field broadcasts the SkillDamage
  packet so every client sees the numbers
- cooldowns: `cooldown_time` from the skill level doc, floor of 750ms
  between swings

### Idle routines (wander)

Out of battle — no `battle`, no scripted patrol — a mob rolls its weighted
idle actions (`action.actions`, each entry an animation name + probability):

- `Idle_*` (and unknown names): stand in the idle pose for ~1s, then re-roll
- `Bore_*`: play the named sequence once as an emote (its animation time,
  4s fallback), then stand
- `Walk_*` / `Run_*`: a wander leg — a random walkable point inside the
  mob's `move_area` around its spawn point (`Navigation.random_point_around/3`),
  walked at the routine's gait (the other gait stands in when the named one
  is zero; a mob with no locomotion at all never starts a leg)

The leg rides the battle walk machinery as battle mode `:wander` (same
pathing, step snapping and control streaming as the chase, minus a target);
arrival within 30 units hands the mob back to its routines — without the
trip-home heal or attacker-tag clear (only returning home heals). A mob
without a move area stays at its post. Engaging cancels the routine and any
bore emote; losing the target returns the mob to the roll.

The random-point query is the mesh library's circle sampler: it
area-weights the polygons touching the circle and returns a point on the
chosen polygon, which can sit slightly beyond the circle's edge.

### Clock caveat

All mob deadlines (scan cadence, re-path windows, engagement holds) live
on `Ms2ex.sync_ticks/0` — monotonic ms since first call in this VM, always
starting at 0. The raw BEAM monotonic base itself can sit below zero, so
comparing a constant-0 (or otherwise absolute) deadline against raw
`System.monotonic_time` silently never fires; this is exactly what killed
sight aggro and aggro reset on first deployment. `Npc.tick`, the damage
path and every seed/comparison in `Field.Npc.Battle` and `FieldNpc` must
stay on the one base.

### Return home

When a mob loses its target while displaced from where it spawned (more
than 150 units away), it switches to a return walk: a navmesh path back to
its spawn point at run speed. It keeps scanning on the way and re-engages
a player who comes back into sight (or attacks it). Once within 60 units
of home it goes idle, heals to full, and clears its attacker tags so the
next fight tags its own attackers; the healed HP is announced with a stat
update. Mobs that lose aggro without having left their spawn area just go
idle. A mob killed on the way home keeps its damage records for drops and
experience.

### Control packets

- one control entry per packet for the periodic loop (single-npc controls,
  matching the wire behavior the client sees in normal play — multi-entry
  batches in the periodic loop froze mobs and lost HP-bar transitions on
  the client), plus state byte: Walk (2) while the mob is moving, PcSkill
  reaction (16) while engaged but standing — which is what arms the field
  HP bar — Idle (1) otherwise. Dead/corpse entries keep their dedicated
  single-entry forms
- boss target slot: while engaged, the aggro target's player object id
  (arms the boss HP bar); while idle, the field's default (nearest player),
  mirroring a freshly-aggroed boss
- animation: Run_A (or Walk_A) sequence id while chasing, Attack_Idle_A /
  Idle_A when standing in battle, Idle_A when disengaging

### Navmesh pathfinding (`Ms2ex.Navigation`)

The navmesh document per xblock stores tiles with vertices and polygon
vertex loops only — no polygon neighbor links — so the server builds its own
graph once per map (cached in `:persistent_term`): one node per convex
polygon, linked where polygons share an edge. Edges are welded by quantized
vertex position, which also connects polygons across tile borders (the
ingest bakes Detour tiles without neighbor data).

- nearest-polygon queries run over a uniform grid index (4m cells) with
  ring expansion, instead of scanning every polygon — this is what keeps
  per-step floor snapping cheap with many mobs
- `find_path/3`: closest walkable point for both endpoints, A* over polygon
  centers, then the funnel algorithm (string pulling) over the corridor's
  shared edges produces the final corner path
- no path (disconnected islands, off-mesh endpoint) → `:error`

Disconnected walkable islands are common in the generated meshes (small
props, ledges, phased quest rooms); paths within one island work, across
islands return :error.

## Metadata

The npc document carries an `ai_path` string (the client's AI script for
the npc) and a `distance` block (`sight`, `sight_height_up`,
`sight_height_down`, `last_sight_radius`, `last_sight_height_up`,
`last_sight_height_down`, `avoid`). The `action` block projects the patrol
speeds (`walk_speed`, `run_speed`), the idle wander radius (`move_area`)
and the weighted idle routines (`actions`, name + probability pairs).
Skill docs project each attack's `magic_path_id`, `arrow.overlap` and
animation `point` (keyframe name); animation docs project each sequence's
keyframe times. All are projected by the ingest; `ai_path` is unused
until the AI-tree runtime lands.

## Behavior notes

- aggro: mobs acquire targets by proximity scan and also engage a player
  who attacks them from outside sight distance.
- battle routine: chase the target and stop inside attack range.
  `stop_range` derives from the first skill's attack range.
- idle wander rolls a standby task with a fixed ~1s stand beat between
  rolls; the swing timing is the motion sequence's playback with the hit
  at a fixed 40% mark rather than the animation's attack keyframes.
- engagement state byte: a mob holds PcSkill reaction (16) while engaged
  and standing (it arms the field HP bar).
- the idle boss target slot keeps the nearest-player fallback.
- pathfinding is a self-contained A* + funnel over the shared navmesh
  documents; there is no crowd steering, fly-advance, or jump-link
  traversal.

## Still missing

- AI decision-tree runtime: the battle/battle-end XML trees (trace, skill,
  target-policy, conditions, weighted selects, per-node cool-times, ai
  presets, extra data) that drive per-mob combat behavior. `ai_path` is
  projected and ready to key them.
- mob skill casting beyond the first entry: skill rotation across entries,
  attack-prism target resolution (multi-target / splash), apply on-hit
  effects (dot, knockback, buffs). Single-entry cast + reverse damage
  pipeline + SkillDamage broadcast are done; player death flow exists.
- target policies beyond nearest: far / mid / random band / buff-marker
  / grabbed-user targets, aggro against other npcs (friendly == 1 mobs
  fight hostile mobs), pet taming behavior, summon/slave relationships.
- combat time tracking (battle-time conditions), jump/knockback handling,
  fly movement for airborne mobs.

## Known gaps

- The client sometimes does not render a released seed while the local
  player moves: the records are byte-identical to the ones that render
  (verified with decoded wire logs — every swing's release goes out with
  a unique cast id, per-victim record uid, sane aim, cast-anchored tick),
  the drop is movement-correlated (a standing player sees every seed),
  and flat terrain rules out the client's terrain raycast. The remaining
  unknown lives inside the client's spawn chain — the next step is
  instrumenting its target-record handler and magic spawn path.
- Attack cadence is the flat 750ms cooldown floor plus the swing's
  playback; retail paces swings through the mob's AI script — per-node
  cooldowns of seconds and post-attack standbys (e.g. the "A Simple Job"
  chimera swings every ~3.7s in ms2ex where retail gates it to one chain
  per several seconds). The fix is the AI-script runtime: project AI
  scripts into docs, drive the mob through its node graph, and gate
  swings on the real node cooldowns — landable in stages (projection and
  the cadence nodes first, the remaining node types after).
- Mobs always swing their first skill; retail mobs rotate through their
  skill list per their AI script (with per-node cooldowns and approach
  distances).
- Motions after the hitting motion never announce: a swing whose
  striking motion is not its last stops announcing at the hit, and the
  windup motion's own attack never fires (retail fires it — no damage,
  but it renders its projectile and applies its on-hit effects).
- A firing motion's later attack points never fire: multi-hit flails
  (several attack points, each with its own rate) resolve only their
  first hit, so a victim takes one hit per swing where retail takes one
  per point.
- Motions with a move distance never lunge the mob forward mid-swing.
- On-hit entry conditions are evaluated only against buff presence
  (owner/caster/target) — the ingest projects no other begin-condition
  aspects (none are populated on attack entries today; re-audit with the
  ingest's --survey-attack-conditions probe before assuming a new one).
