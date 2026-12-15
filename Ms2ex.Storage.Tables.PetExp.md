# `Ms2ex.Storage.Tables.PetExp`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/storage/table/pet_exp.ex#L1)

`petexp.xml`: exp required per pet level, keyed by pet rarity
(1 = normal .. 6 = artifact).

# `to_next_level`

```elixir
@spec to_next_level(level :: pos_integer(), rarity :: pos_integer()) ::
  {:ok, non_neg_integer()} | :error
```

Returns `{:ok, exp_to_next_level}` for a pet level and rarity, or :error.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
