defmodule Ms2ex.NpcDialogue do
  @moduledoc """
  Walks a talk script (npc or quest `script:<id>` document).

  A script is a map of states; each state holds pages (`contents`) and a page
  may carry distractors, the selectable answers of the page. The client shows
  the page the server announces as `(state_id, index)` and answers with the
  picked distractor index (or anything for a plain "next").

  Which states a character may be shown is the caller's knowledge: it comes
  in as an `eligible?` predicate over states.
  """

  alias Ms2ex.Storage

  @type position :: %{state_id: integer(), index: integer()}
  @type eligible :: (map() -> boolean())

  @doc """
  Resolves where the talk goes after the client answers `pick` on `position`:
  the goto state of the picked distractor, else the next page of the state,
  else the end of the talk (`:close`).

  A distractor names several goto candidates: one of those the script has
  and the character is eligible for is taken at random, falling back to its
  `goto_fail` candidates the same way.

  `pick` is client input: an out-of-range pick ends the talk.
  """
  @spec advance(map(), position(), integer(), eligible()) ::
          {:ok, %{id: integer()}, integer()} | :close
  def advance(script, %{state_id: state_id, index: index}, pick, eligible?) do
    state = Storage.Scripts.state(script, state_id)

    case Enum.at(state.contents, index) do
      nil ->
        :close

      %{distractors: [_ | _] = distractors} ->
        pick_distractor(script, state, index, distractors, pick, eligible?)

      _content ->
        next_page(state, index)
    end
  end

  defp pick_distractor(_script, _state, _index, _distractors, pick, _eligible?) when pick < 0,
    do: :close

  defp pick_distractor(script, state, index, distractors, pick, eligible?) do
    case Enum.at(distractors, pick) do
      nil ->
        :close

      distractor ->
        # shuffled, so the choice is random among the eligible candidates
        case first_state(script, Enum.shuffle(distractor.goto), eligible?) ||
               first_state(script, Enum.shuffle(distractor.goto_fail), eligible?) do
          nil -> next_page(state, index)
          target -> {:ok, target, 0}
        end
    end
  end

  defp next_page(state, index) do
    if index < length(state.contents) - 1, do: {:ok, state, index + 1}, else: :close
  end

  defp first_state(script, ids, eligible?) do
    Enum.find_value(ids, fn id ->
      state = Storage.Scripts.state(script, id)
      if state != nil and eligible?.(state), do: state
    end)
  end
end
