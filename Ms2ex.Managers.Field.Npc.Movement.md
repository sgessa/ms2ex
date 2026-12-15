# `Ms2ex.Managers.Field.Npc.Movement`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/managers/field/npc/movement.ex#L1)

The pathed-walk engine shared by every field walker: mobs chasing a
target, trips home, idle wander legs and summoned pets all advance
along navmesh routes through here.

`walk_chase_route/4` is the step function — re-paths when the route is
stale (consumed, target drifted, cadence due), advances along it for
the time elapsed, extends a consumed route in the same tick so a run
never stutters into a stand, and presents the result as locomotion
(run while real progress is made, idle otherwise). `stand/4` holds
position facing a target, announcing itself only when something
actually changed.

# `face_toward`

Actors face along their move direction: yaw from the horizontal
direction, degrees. With the front axis stored negated in the transform
(M21 = -x, M22 = -y), a direction (dx, dy) yields yaw = atan2(dx, -dy).
A zero-length direction keeps the current heading.

# `stand`

Hold position facing the target; marks dirty only on a real change.

# `stationary?`

An actor with any locomotion speed can move; one with neither is rooted.

# `walk_chase_route`

One pathed-walk step toward the target position: stale routes re-path,
consumed routes extend in the same tick (a stand tick makes the client
restart the walk animation and drop interpolation, which reads as
flicker and micro-teleports), and the presentation follows real
movement — progress runs, no progress idles.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
