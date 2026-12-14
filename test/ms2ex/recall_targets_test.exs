defmodule Ms2ex.RecallTargetsTest do
  use Ms2ex.DataCase, async: true

  alias Ms2ex.GameHandlers.Helper.Recall
  alias Ms2ex.Managers

  import Ms2ex.Packets.PacketReader

  # Prompt resolution pushes the caster's unavailable lines to the caster's
  # own session; the caster's session pid is the test process, so every
  # line is directly assertable.

  test "online members the prompt cannot reach are reported to the caster" do
    caster = caster()
    dead = member(2)
    near = member(3)

    Mimic.stub(Managers.Character, :call, fn
      2, :lookup -> {:ok, live(id: 2, name: "Dead", dead?: true)}
      3, :lookup -> {:ok, live(id: 3, name: "Near", field_pid: caster.field_pid)}
    end)

    assert {:recall_drop, :no_promptable_members} =
             Recall.prompt_targets([dead, near, member(9, online?: false)], caster)

    assert_receive {:push, dead_line}
    assert {7, "Dead", 2} = open_line(dead_line)

    assert_receive {:push, near_line}
    assert {7, "Near", 2} = open_line(near_line)
  end

  test "healthy members on other fields become prompt targets without a line" do
    Mimic.stub(Managers.Character, :call, fn
      2, :lookup -> {:ok, live(id: 2, name: "Away", field_pid: spawn(fn -> :ok end))}
    end)

    assert {:ok, targets} = Recall.prompt_targets([member(2)], caster())
    assert targets == [%{id: 2, sender_session_pid: self()}]
    refute_received {:push, _packet}
  end

  test "offline members are dropped without a lookup or a line" do
    Mimic.stub(Managers.Character, :call, fn
      _id, :lookup -> raise "offline members must not be looked up"
    end)

    assert {:recall_drop, :no_promptable_members} =
             Recall.prompt_targets([member(2, online?: false)], caster())

    refute_received {:push, _packet}
  end

  defp caster(attrs \\ []) do
    %{
      id: 1,
      name: "Leader",
      map_id: 30,
      field_pid: spawn(fn -> :ok end),
      sender_session_pid: self()
    }
    |> Map.merge(Map.new(attrs))
  end

  defp member(id, attrs \\ []) do
    %{id: id, online?: true}
    |> Map.merge(Map.new(attrs))
  end

  defp live(attrs) do
    %{
      id: 0,
      name: "",
      dead?: false,
      field_pid: nil,
      sender_session_pid: self()
    }
    |> Map.merge(Map.new(attrs))
  end

  # the caster/member notice layout shared by modes 5 and 7
  defp open_line(packet) do
    <<0x8E, 0x00, payload::binary>> = packet
    {mode, payload} = get_byte(payload)
    {name, payload} = get_ustring(payload)
    {result, ""} = get_byte(payload)

    {mode, name, result}
  end
end
