# `Ms2ex.NpcDialogue`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/npc_dialogue.ex#L1)

Walks a talk script (npc or quest `script:<id>` document).

A script is a map of states; each state holds pages (`contents`) and a page
may carry distractors, the selectable answers of the page. The client shows
the page the server announces as `(state_id, index)` and answers with the
picked distractor index (or anything for a plain "next").

Which states a character may be shown is the caller's knowledge: it comes
in as an `eligible?` predicate over states.

# `eligible`

```elixir
@type eligible() :: (map() -&gt; boolean())
```

# `position`

```elixir
@type position() :: %{state_id: integer(), index: integer()}
```

# `advance`

```elixir
@spec advance(map(), position(), integer(), eligible()) ::
  {:ok, %{id: integer()}, integer()} | :close
```

Resolves where the talk goes after the client answers `pick` on `position`:
the goto state of the picked distractor, else the next page of the state,
else the end of the talk (`:close`).

A distractor names several goto candidates: one of those the script has
and the character is eligible for is taken at random, falling back to its
`goto_fail` candidates the same way.

`pick` is client input: an out-of-range pick ends the talk.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
