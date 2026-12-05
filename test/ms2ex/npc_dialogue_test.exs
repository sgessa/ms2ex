defmodule Ms2ex.NpcDialogueTest do
  use ExUnit.Case, async: true

  alias Ms2ex.NpcDialogue

  defp content(distractors \\ []), do: %{text: "t", button_type: 0, distractors: distractors}

  defp distractor(goto, goto_fail \\ []), do: %{goto: goto, goto_fail: goto_fail}

  defp state(id, contents), do: %{id: id, type: :script, contents: contents}

  defp script(states) do
    %{states: Map.new(states, fn state -> {Integer.to_string(state.id), state} end)}
  end

  test "a page without distractors advances to the next page of the same state" do
    script = script([state(30, [content(), content()])])

    assert {:ok, %{id: 30}, 1} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "the last page of a state without distractors ends the talk" do
    script = script([state(30, [content(), content()])])

    assert :close = NpcDialogue.advance(script, %{state_id: 30, index: 1}, 0)
  end

  test "the picked distractor jumps to its goto state at the first page" do
    script =
      script([
        state(30, [content([distractor([31]), distractor([32])])]),
        state(31, [content()]),
        state(32, [content(), content()])
      ])

    assert {:ok, %{id: 31}, 0} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 0)
    assert {:ok, %{id: 32}, 0} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 1)
  end

  test "a goto naming a state the script lacks falls through to the next candidate" do
    script =
      script([
        state(30, [content([distractor([999, 31])])]),
        state(31, [content()])
      ])

    assert {:ok, %{id: 31}, 0} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "goto_fail is used when no goto state exists" do
    script =
      script([
        state(30, [content([distractor([999], [31])])]),
        state(31, [content()])
      ])

    assert {:ok, %{id: 31}, 0} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "a distractor that resolves to no state continues the state's pages" do
    script = script([state(30, [content([distractor([999])]), content()])])

    assert {:ok, %{id: 30}, 1} = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "a pick outside the distractor list ends the talk" do
    script =
      script([
        state(30, [content([distractor([31])])]),
        state(31, [content()])
      ])

    assert :close = NpcDialogue.advance(script, %{state_id: 30, index: 0}, 1)
    assert :close = NpcDialogue.advance(script, %{state_id: 30, index: 0}, -1)
  end
end
