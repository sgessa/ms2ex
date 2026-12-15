# `Ms2ex.Types.FieldPet`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/types/field_pet.ex#L1)

A summoned pet on the field: the field actor rendering a pet item.
Wild pets (taming targets) carry a taming rank and no owner.

# `t`

```elixir
@type t() :: %Ms2ex.Types.FieldPet{
  animation: term(),
  battle: term(),
  dead?: term(),
  item: term(),
  last_control_at: term(),
  last_tame_at: term(),
  map_id: term(),
  npc: term(),
  object_id: term(),
  owner_character_id: term(),
  owner_object_id: term(),
  pet: term(),
  position: term(),
  rotation: term(),
  scale: term(),
  send_control?: term(),
  seq_counter: term(),
  skin_id: term(),
  stats: term(),
  taming_points: term(),
  taming_rank: term(),
  velocity: term(),
  wild_ai: term()
}
```

# `name`

The pet's display name, falling back to the metadata name for wild pets.

# `new`

```elixir
@spec new(keyword() | map()) :: t()
```

---

*Consult [api-reference.md](api-reference.md) for complete listing*
