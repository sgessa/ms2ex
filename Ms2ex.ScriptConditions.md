# `Ms2ex.ScriptConditions`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/script_conditions.ex#L1)

Talk-gating conditions of script states (the `conditions` block of a
`script:<id>` document).

A state without a condition is open to everyone. Inside a condition an
unset field (`nil`, an empty list or map, a `false` flag) imposes nothing,
and a `required: false` entry negates its assertion: the quest must not be
started, the level must stay below the value, and so on.

# `met?`

```elixir
@spec met?(map() | nil, integer(), Ms2ex.Schema.Character.t()) :: boolean()
```

Whether `character` may be shown state `state_id` of `script`.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
