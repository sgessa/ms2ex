# `Ms2ex.Storage.Maps`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/storage/maps.ex#L1)

# `get_bounds`

# `get_cube_skills`

# `get_field_spawn`

```elixir
@spec get_field_spawn(integer()) :: map()
```

Spawn point to drop a player onto when they enter a field. Entering flush
with the floor drops the player through it, so the arrival sits above the
spawn point and falls the short distance.

# `get_fluid_surfaces`

Fishable water cells of a map, keyed by their block coordinate: the surface
of a fluid column that is not shallow.

# `get_interact_objects`

# `get_meta`

# `get_mob_gates`

# `get_mob_spawns`

# `get_npc_spawns`

# `get_object_weapons`

# `get_portal`

# `get_portals`

# `get_property`

# `get_region_skills`

# `get_revival_return_id`

# `get_spawn`

One of the map's enabled spawn points, picked at random. Respawns use it
directly (the player is placed on the exact coordinate); field entry
builds on it (see `get_field_spawn/1`) so the player drops in from above.

# `recall_allowed?`

```elixir
@spec recall_allowed?(integer()) :: boolean()
```

---

*Consult [api-reference.md](api-reference.md) for complete listing*
