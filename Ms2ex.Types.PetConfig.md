# `Ms2ex.Types.PetConfig`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/types/pet_config.ex#L1)

Per-pet auto-behaviour config the client edits while the pet is summoned:
potion auto-use thresholds and the loot pickup filter. Held on the
character's pet state while summoned and persisted on the pet item's
data (`data.pet_config`); defaults apply for items never configured.

# `potion`

```elixir
@type potion() :: %{index: integer(), threshold: float(), item_id: integer()}
```

# `t`

```elixir
@type t() :: %Ms2ex.Types.PetConfig{loot_config: term(), potion_config: term()}
```

# `get`

```elixir
@spec get(item :: map()) :: t()
```

Reads the config off an item's data map, falling back to defaults.

# `new`

```elixir
@spec new() :: t()
```

# `put`

```elixir
@spec put(item :: map(), t()) :: map()
```

Writes the config back into an item's data map.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
