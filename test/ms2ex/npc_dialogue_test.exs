defmodule Ms2ex.NpcDialogueTest do
  use ExUnit.Case, async: true

  alias Ms2ex.NpcDialogue

  defp content(distractors \\ []), do: %{text: "t", button_type: 0, distractors: distractors}

  defp distractor(goto, goto_fail \\ []), do: %{goto: goto, goto_fail: goto_fail}

  defp state(id, contents), do: %{id: id, type: :script, contents: contents}

  defp script(states) do
    %{states: Map.new(states, fn state -> {Integer.to_string(state.id), state} end)}
  end

  defp anyone(_state), do: true

  defp only(ids), do: &(&1.id in ids)

  defp advance(script, position, pick, eligible? \\ &anyone/1),
    do: NpcDialogue.advance(script, position, pick, eligible?)

  test "a page without distractors advances to the next page of the same state" do
    script = script([state(30, [content(), content()])])

    assert {:ok, %{id: 30}, 1} = advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "the last page of a state without distractors ends the talk" do
    script = script([state(30, [content(), content()])])

    assert :close = advance(script, %{state_id: 30, index: 1}, 0)
  end

  test "the picked distractor jumps to its goto state at the first page" do
    script =
      script([
        state(30, [content([distractor([31]), distractor([32])])]),
        state(31, [content()]),
        state(32, [content(), content()])
      ])

    assert {:ok, %{id: 31}, 0} = advance(script, %{state_id: 30, index: 0}, 0)
    assert {:ok, %{id: 32}, 0} = advance(script, %{state_id: 30, index: 0}, 1)
  end

  test "a goto naming a state the script lacks falls through to the next candidate" do
    script =
      script([
        state(30, [content([distractor([999, 31])])]),
        state(31, [content()])
      ])

    assert {:ok, %{id: 31}, 0} = advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "goto takes the candidate the character is eligible for" do
    script =
      script([
        state(30, [content([distractor([31, 32, 33])])]),
        state(31, [content()]),
        state(32, [content()]),
        state(33, [content()])
      ])

    position = %{state_id: 30, index: 0}

    assert {:ok, %{id: 32}, 0} = advance(script, position, 0, only([32]))
    assert {:ok, %{id: 33}, 0} = advance(script, position, 0, only([33]))
  end

  test "goto takes any of several eligible candidates" do
    script =
      script([
        state(30, [content([distractor([31, 32, 33])])]),
        state(31, [content()]),
        state(32, [content()]),
        state(33, [content()])
      ])

    taken =
      for _ <- 1..200, into: MapSet.new() do
        {:ok, %{id: id}, 0} = advance(script, %{state_id: 30, index: 0}, 0, only([31, 33]))
        id
      end

    assert taken == MapSet.new([31, 33])
  end

  test "goto_fail is used when no goto state exists" do
    script =
      script([
        state(30, [content([distractor([999], [31])])]),
        state(31, [content()])
      ])

    assert {:ok, %{id: 31}, 0} = advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "goto_fail is used when the character is eligible for no goto state" do
    script =
      script([
        state(30, [content([distractor([31, 32], [33])])]),
        state(31, [content()]),
        state(32, [content()]),
        state(33, [content()])
      ])

    assert {:ok, %{id: 33}, 0} = advance(script, %{state_id: 30, index: 0}, 0, only([33]))
  end

  test "a distractor that resolves to no state continues the state's pages" do
    script = script([state(30, [content([distractor([999])]), content()])])

    assert {:ok, %{id: 30}, 1} = advance(script, %{state_id: 30, index: 0}, 0)
  end

  test "a distractor whose candidates are all ineligible continues the state's pages" do
    script =
      script([
        state(30, [content([distractor([31], [32])]), content()]),
        state(31, [content()]),
        state(32, [content()])
      ])

    assert {:ok, %{id: 30}, 1} = advance(script, %{state_id: 30, index: 0}, 0, only([]))
  end

  test "a pick outside the distractor list ends the talk" do
    script =
      script([
        state(30, [content([distractor([31])])]),
        state(31, [content()])
      ])

    assert :close = advance(script, %{state_id: 30, index: 0}, 1)
    assert :close = advance(script, %{state_id: 30, index: 0}, -1)
  end
end
