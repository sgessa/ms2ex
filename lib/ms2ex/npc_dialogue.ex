defmodule Ms2ex.NpcDialogue do
  @moduledoc """
  Walks a talk script (npc or quest `script:<id>` document).

  A script is a map of states; each state holds pages (`contents`) and a page
  may carry distractors, the selectable answers of the page. The client shows
  the page the server announces as `(state_id, index)` and answers with the
  picked distractor index (or anything for a plain "next").
  """

  alias Ms2ex.Storage

  @type position :: %{state_id: integer(), index: integer()}

  @doc """
  Resolves where the talk goes after the client answers `pick` on `position`:
  the goto state of the picked distractor, else the next page of the state,
  else the end of the talk (`:close`).

  `pick` is client input: an out-of-range pick ends the talk.
  """
  @spec advance(map(), position(), integer()) ::
          {:ok, %{id: integer()}, integer()} | :close
  def advance(script, %{state_id: state_id, index: index}, pick) do
    state = Storage.Scripts.state(script, state_id)

    case Enum.at(state.contents, index) do
      nil ->
        :close

      %{distractors: [_ | _] = distractors} ->
        pick_distractor(script, state, index, distractors, pick)

      _content ->
        next_page(state, index)
    end
  end

  defp pick_distractor(_script, _state, _index, _distractors, pick) when pick < 0, do: :close

  defp pick_distractor(script, state, index, distractors, pick) do
    case Enum.at(distractors, pick) do
      nil ->
        :close

      distractor ->
        # TODO filter the goto candidates through the script's `conditions`
        # block; until it is read, the first existing state is taken
        case first_state(script, distractor.goto) || first_state(script, distractor.goto_fail) do
          nil -> next_page(state, index)
          target -> {:ok, target, 0}
        end
    end
  end

  defp next_page(state, index) do
    if index < length(state.contents) - 1, do: {:ok, state, index + 1}, else: :close
  end

  defp first_state(script, ids) do
    Enum.find_value(ids, &Storage.Scripts.state(script, &1))
  end
end
