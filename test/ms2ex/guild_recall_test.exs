defmodule Ms2ex.GuildRecallTest do
  use ExUnit.Case, async: true

  alias Ms2ex.Managers.GuildServer
  alias Ms2ex.Packets
  import Ms2ex.Packets.PacketReader

  # Summon request pushes go through Net.SenderSession.push/2, a bare send
  # of {:push, packet}; the recall targets carry the test process as their
  # session pid, making every pushed packet directly assertable.

  setup do
    guild = %GuildServer{id: 500, guild: %{leader_id: 1}, members: %{}, pending_invites: %{}}
    {:ok, guild: guild}
  end

  test "start_recall prompts targets and stores the request", %{guild: guild} do
    guild = add_members(guild, [2])

    assert {:reply, {:ok, recall}, state} =
             GuildServer.handle_call({:start_recall, caster(), [target(2)]}, nil, guild)

    assert_receive {:push, packet}
    assert {4, 1, "Leader", request_id} = open_request(packet)
    assert request_id == recall.id
    assert recall.id < 0

    assert recall.targets == [target(2)]
    assert recall.summoner == %{id: 1, name: "Leader"}
    assert state.recall == recall
  end

  test "start_recall requires membership, is single-flight, and needs targets", %{guild: guild} do
    guild = add_members(guild, [2])

    assert {:reply, {:error, :not_member}, ^guild} =
             GuildServer.handle_call({:start_recall, caster(id: 9), [target(2)]}, nil, guild)

    assert {:reply, {:error, :no_targets}, ^guild} =
             GuildServer.handle_call({:start_recall, caster(), []}, nil, guild)

    # candidates outside the guild are filtered before the empty check
    assert {:reply, {:error, :no_targets}, ^guild} =
             GuildServer.handle_call({:start_recall, caster(), [target(9)]}, nil, guild)

    assert {:reply, {:ok, _recall}, state} =
             GuildServer.handle_call({:start_recall, caster(), [target(2)]}, nil, guild)

    assert {:reply, {:error, :recall_in_progress}, _state} =
             GuildServer.handle_call({:start_recall, caster(), [target(2)]}, nil, state)
  end

  test "accept validates the request id, prunes the target, and clears on the last one", %{
    guild: guild
  } do
    guild = add_members(guild, [2])
    guild = %{guild | recall: request(targets: [target(2)])}

    # a forged or stale request id does not pull anyone
    assert {:reply, {:error, :no_recall}, ^guild} =
             GuildServer.handle_call({:recall_reply, 2, guild.recall.id + 1, true}, nil, guild)

    # an unknown accepter and the caster themselves are dropped
    assert {:reply, {:error, :no_recall}, ^guild} =
             GuildServer.handle_call({:recall_reply, 3, guild.recall.id, true}, nil, guild)

    assert {:reply, {:error, :no_recall}, ^guild} =
             GuildServer.handle_call({:recall_reply, 1, guild.recall.id, true}, nil, guild)

    assert {:reply, {:ok, caster_id}, state} =
             GuildServer.handle_call({:recall_reply, 2, guild.recall.id, true}, nil, guild)

    assert caster_id == 1
    assert state.recall == nil
  end

  test "decline and busy replies prune the target; an emptied request clears", %{guild: guild} do
    guild = add_members(guild, [2, 3])
    guild = %{guild | recall: request(targets: [target(2), target(3)])}

    assert {:reply, {:error, :declined}, state} =
             GuildServer.handle_call({:recall_reply, 2, guild.recall.id, false}, nil, guild)

    assert [%{id: 3}] = state.recall.targets

    assert {:noreply, state} = GuildServer.handle_cast({:recall_busy, 3, "Leader"}, state)

    assert state.recall == nil

    # a busy reply naming another caster leaves the request alone
    assert {:noreply, ^state} = GuildServer.handle_cast({:recall_busy, 2, "SomeoneElse"}, state)
  end

  test "expiry retires the pending request without pushing anything", %{guild: guild} do
    guild = add_members(guild, [2])
    guild = %{guild | recall: request(targets: [target(2)])}

    assert {:noreply, state} = GuildServer.handle_info({:end_recall, guild.recall.id}, guild)
    assert state.recall == nil
    refute_received {:push, _packet}
  end

  test "leaving members are pruned from the targets; an emptied request clears", %{guild: guild} do
    guild = add_members(guild, [2, 3])
    guild = %{guild | recall: request(targets: [target(2), target(3)])}

    assert {:reply, {:ok, _state}, state} =
             GuildServer.handle_call({:member_offline, %{id: 2, name: "Member"}}, nil, guild)

    assert [%{id: 3}] = state.recall.targets

    assert {:reply, {:ok, _state}, state} =
             GuildServer.handle_call({:member_offline, %{id: 3, name: "Member"}}, nil, state)

    assert state.recall == nil
  end

  test "the request packet carries the guild type, caster name and request id" do
    packet = Packets.RecallUser.request(1, "enki", 1234)

    assert <<0x8E, 0x00, _payload::binary>> = packet
    assert {4, 1, "enki", 1234} = open_request(packet)
  end

  defp caster(attrs \\ []) do
    %{
      id: 1,
      name: "Leader",
      map_id: 30,
      online?: true,
      sender_session_pid: self()
    }
    |> Map.merge(Map.new(attrs))
  end

  defp target(id), do: %{id: id, sender_session_pid: self()}

  defp add_members(guild, ids) do
    members =
      Enum.reduce(ids, %{1 => %{character_id: 1, name: "Leader", online?: true}}, fn id,
                                                                                     members ->
        Map.put(members, id, %{character_id: id, online?: true})
      end)

    %{guild | members: members}
  end

  defp request(attrs) do
    %{id: 1234, summoner: %{id: 1, name: "Leader"}, targets: [], type: 1}
    |> Map.merge(Map.new(attrs))
  end

  defp open_request(packet) do
    # opcode 0x8E RECALL_USER, then the request layout
    <<0x8E, 0x00, payload::binary>> = packet
    {mode, payload} = get_byte(payload)
    {type, payload} = get_byte(payload)
    {name, payload} = get_ustring(payload)
    {request_id, ""} = get_int(payload)

    {mode, type, name, request_id}
  end
end
