defmodule Ms2ex.NpcTalkPacketTest do
  use Ms2ex.DataCase, async: true

  alias Ms2ex.Packets

  import Ms2ex.Packets.PacketReader

  @npc_object_id 50_000_001

  test "respond serializes the talk choice menu for a select state" do
    state = %{type: :select, id: 0, contents: [%{text: "pick one"}]}

    bytes = Packets.NpcTalk.respond(@npc_object_id, 0x0E, state)

    {opcode, packet} = get_short(bytes)
    {command, packet} = get_byte(packet)
    {object_id, packet} = get_int(packet)
    {talk_type, packet} = get_byte(packet)
    {state_id, packet} = get_int(packet)
    {index, packet} = get_int(packet)
    {button, packet} = get_int(packet)

    assert {opcode, command} == {0x4C, 0x1}
    assert object_id == @npc_object_id
    # Quest | Talk | Select flags together
    assert talk_type == 0x0E
    assert {state_id, index} == {0, 0}
    # SelectableTalk renders the menu options
    assert button == 0x5
    assert packet == <<>>
  end

  test "respond keeps the quest band button on quest states" do
    state = %{type: :quest, id: 100, contents: [%{text: "accept?"}]}

    bytes = Packets.NpcTalk.respond(@npc_object_id, 0x04, state)

    {opcode, packet} = get_short(bytes)
    {command, packet} = get_byte(packet)
    {object_id, packet} = get_int(packet)
    {talk_type, packet} = get_byte(packet)
    {state_id, packet} = get_int(packet)
    {index, packet} = get_int(packet)
    {button, packet} = get_int(packet)

    assert {opcode, command} == {0x4C, 0x1}
    assert object_id == @npc_object_id
    assert talk_type == 0x04
    assert state_id == 100
    assert index == 0
    # the 100s accept band shows Accept/Decline
    assert button == 0x6
    assert packet == <<>>
  end

  describe "continue frames walk script pages" do
    defp continue_frame(talk_type, quest_id, state, index) do
      decoded =
        Packets.Decoder.decode(:send, Packets.NpcTalk.continue(talk_type, quest_id, state, index))

      assert decoded.rest == <<>>
      assert decoded.command == :continue
      assert %{talk_type: ^talk_type, quest_id: ^quest_id} = decoded.fields

      {decoded.fields.state_id, decoded.fields.index, decoded.fields.button}
    end

    defp page(distractors \\ []), do: %{text: "t", button_type: 0, distractors: distractors}

    test "every page but the last offers next" do
      state = %{type: :script, id: 40, contents: [page(), page()]}

      assert continue_frame(0x02, 0, state, 0) == {40, 0, 0x4}
      assert continue_frame(0x02, 0, state, 1) == {40, 1, 0x3}
    end

    test "a page with distractors offers the selectable options" do
      state = %{type: :script, id: 30, contents: [page([%{goto: [31], goto_fail: []}])]}

      assert continue_frame(0x02, 0, state, 0) == {30, 0, 0x9}
    end

    test "quest states keep their band button on the last page only" do
      state = %{type: :quest, id: 300, contents: [page(), page()]}

      assert continue_frame(0x04, 94_000_272, state, 0) == {300, 0, 0x4}
      assert continue_frame(0x04, 94_000_272, state, 1) == {300, 1, 0x7}
    end
  end
end
