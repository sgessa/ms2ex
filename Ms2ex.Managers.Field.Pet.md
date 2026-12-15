# `Ms2ex.Managers.Field.Pet`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/managers/field/pet.ex#L1)

Summoned pets on the field: the control stream and the follow behavior.

Pets ride the same npc control machinery (dirty-flag entries in
ControlNpc, spawned and animated by the client from that stream) and
move through the battle chase engine with attacks disabled: a navmesh
trace inside the mid band, a stand inside the near band, a stand beyond
the far band, a warp to the owner beyond the pet's metadata warp
distance, and a warp once an unreachable owner (platforms, ledges)
defeats the pathing for a grace period. Inside the near band the pet
stands at its owner's side.

# `apply_forced_capture`

Forced taming captures the wild pet regardless of its gauge (the
reference's ForcedTaming items skip the readiness requirement).

# `apply_snare_hit`

A snare (trap skill) hit captures a live wild pet at or above the capture
gauge — below it the snare fails and only re-announces the gauge. A
captured pet is marked dead: the corpse plays out and the pet item drops
on the field (see `Field.complete_capture/3`).

# `apply_taming_hit`

Applies a taming hit to a live wild pet; caps at the ready threshold.

# `control_view`

# `follow`

Pet follow, per the pet AI script (AI_DefaultPetTaming preset default)
plus the pet metadata warp distance and the retail stuck warp.

# `spawn_attrs`

The field-registration attributes for a character's summoned pet: the
npc actor resolved from the pet metadata, anchored on the owner.

# `spawn_wild`

Spawns a wild pet on field state: no owner, a taming rank roll, and no
battle AI (wild pets never damage players — they are the taming target).
State-in/state-out; broadcasts the add.

# `tick`

# `wild_ai`

One wild-pet AI step: picks the behavior preset from the taming gauge and
advances the current action (pathed walk legs and stands) through the
shared movement engine. State-in/state-out like `follow/4`.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
