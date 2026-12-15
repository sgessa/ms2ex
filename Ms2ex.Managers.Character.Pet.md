# `Ms2ex.Managers.Character.Pet`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/managers/character/pet.ex#L1)

The character's summoned pet: which item is out, its auto-behaviour
config and its collection bookkeeping. The state rides the character
struct as volatile runtime state (like `field_pid`) — the field process
owns the spawned actor, this module owns the decision to have one.

Functions are state-in/state-out on the character struct; the field is
never called from here (the field calls in, handlers orchestrate).

# `t`

```elixir
@type t() :: %{
  item: Ms2ex.Schema.Item.t(),
  pet: map(),
  config: Ms2ex.Types.PetConfig.t()
}
```

# `rename`

```elixir
@spec rename(Ms2ex.Schema.Character.t(), String.t()) ::
  {:ok, Ms2ex.Schema.Character.t(), Ms2ex.Schema.Item.t()} | :error
```

Renames the pet item and persists the item row; returns the updated item.

# `set_has_items`

```elixir
@spec set_has_items(Ms2ex.Schema.Character.t(), boolean()) ::
  {:ok, Ms2ex.Schema.Character.t(), Ms2ex.Schema.Item.t()} | :error
```

Flags the pet item's bag as holding (or not holding) items; persists.

# `summon`

```elixir
@spec summon(Ms2ex.Schema.Character.t(), item_uid :: integer()) ::
  {:ok, Ms2ex.Schema.Character.t()} | {:error, :already_summoned | :invalid_pet}
```

# `summoned`

```elixir
@spec summoned(Ms2ex.Schema.Character.t()) :: t() | nil
```

The summoned pet state, or nil when no pet is out.

# `un_summon`

```elixir
@spec un_summon(Ms2ex.Schema.Character.t()) :: Ms2ex.Schema.Character.t()
```

# `unlock_collection`

```elixir
@spec unlock_collection(
  Ms2ex.Schema.Character.t(),
  pet_id :: integer(),
  rarity :: integer()
) ::
  {:updated, Ms2ex.Schema.Character.t()} | :keep
```

Records the pet at its rarity; only a rarity increase updates the entry.
Persists the character row and refreshes the in-memory copy so later
reads can't re-push the unlock.

# `update_loot_config`

```elixir
@spec update_loot_config(Ms2ex.Schema.Character.t(), map()) ::
  Ms2ex.Schema.Character.t()
```

# `update_potion_config`

```elixir
@spec update_potion_config(Ms2ex.Schema.Character.t(), list()) ::
  Ms2ex.Schema.Character.t()
```

---

*Consult [api-reference.md](api-reference.md) for complete listing*
