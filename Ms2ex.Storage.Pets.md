# `Ms2ex.Storage.Pets`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/storage/pets.ex#L1)

`pet:<item id>` documents: the per-pet row — npc appearance, bag slots,
taming ai presets, skill/effects, movement distances, animation timings.

`pet_npc:<npc id>` documents: the pet item id that renders as this npc —
npc spawns whose id is a pet's appearance are tameable wild pets.

# `get_meta`

```elixir
@spec get_meta(item_id :: integer()) :: map() | nil
```

# `pet_id_for_npc`

```elixir
@spec pet_id_for_npc(npc_id :: integer()) :: integer() | nil
```

---

*Consult [api-reference.md](api-reference.md) for complete listing*
