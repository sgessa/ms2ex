# `Ms2ex.Types.ItemPet`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/types/item_pet.ex#L1)

Per-item pet state: the identity and progression a pet item instance
carries (`item.data.pet`). Items created before pet support (or freshly
looted) read through `get/1` into these defaults.

# `t`

```elixir
@type t() :: %Ms2ex.Types.ItemPet{
  evolve_points: term(),
  exp: term(),
  has_items: term(),
  level: term(),
  name: term(),
  rename_remaining: term()
}
```

# `get`

```elixir
@spec get(item :: map()) :: t()
```

Reads the pet state off an item's data map, falling back to defaults.

# `new`

```elixir
@spec new() :: t()
```

# `put`

```elixir
@spec put(item :: map(), t()) :: map()
```

Writes the pet state back into an item's data map.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
