# `Ms2ex.Types.PetConfig`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/types/pet_config.ex#L1)

Per-pet auto-behaviour config the client edits while the pet is summoned:
potion auto-use thresholds and the loot pickup filter. Held in the pet
manager while summoned; defaults apply until the client sends updates.

# `potion`

```elixir
@type potion() :: %{index: integer(), threshold: float(), item_id: integer()}
```

# `t`

```elixir
@type t() :: %Ms2ex.Types.PetConfig{loot_config: term(), potion_config: term()}
```

# `new`

```elixir
@spec new() :: t()
```

---

*Consult [api-reference.md](api-reference.md) for complete listing*
