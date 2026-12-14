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

  test "start_recall prompts targets, notifies the caster, and stores the request", %{
    guild: guild
  } do
    guild = add_members(guild, [2])

    assert {:reply, {:ok, recall}, state} =
             GuildServer.handle_call({:start_recall, caster(), [target(2)]}, nil, guild)

    assert_receive {:push, packet}
    assert {4, 1, "Leader", request_id} = open_request(packet)
    assert request_id == recall.id
    assert recall.id < 0

    # the caster's own line for the request going out
    assert_receive {:push, sent}
    assert {5, "Two", 1} = open_line(sent)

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

    # the caster sees the member summoned
    assert_receive {:push, summoned}
    assert {5, "Two", 0} = open_line(summoned)
  end

  test "decline and busy replies prune the target; an emptied request clears", %{guild: guild} do
    guild = add_members(guild, [2, 3])
    guild = %{guild | recall: request(targets: [target(2), target(3)])}

    assert {:reply, {:error, :declined}, state} =
             GuildServer.handle_call({:recall_reply, 2, guild.recall.id, false}, nil, guild)

    assert [%{id: 3}] = state.recall.targets

    # the caster sees the decliner's refusal
    assert_receive {:push, denied}
    assert {7, "Two", 0} = open_line(denied)

    assert {:noreply, state} = GuildServer.handle_cast({:recall_busy, 3, "Leader"}, state)

    assert state.recall == nil

    # and the busy member's state
    assert_receive {:push, busy}
    assert {7, "Three", 4} = open_line(busy)

    # a busy reply naming another caster leaves the request alone
    assert {:noreply, ^state} = GuildServer.handle_cast({:recall_busy, 2, "SomeoneElse"}, state)
  end

  test "the caster going offline cancels the request; others only get pruned", %{guild: guild} do
    guild = add_members(guild, [2, 3])

    guild = %{
      guild
      | recall: request(summoner: %{id: 2, name: "Two"}, targets: [target(3), target(4)])
    }

    # a target going offline is pruned; the request lives on
    assert {:reply, {:ok, _state}, state} =
             GuildServer.handle_call({:member_offline, %{id: 3, name: "Three"}}, nil, guild)

    assert state.recall.targets == [target(4)]

    # the caster going offline cancels the whole request
    assert {:reply, {:ok, _state}, state} =
             GuildServer.handle_call({:member_offline, %{id: 2, name: "Two"}}, nil, state)

    assert state.recall == nil
  end

  test "an accept from a member who cannot be pulled answers unavailable", %{guild: guild} do
    guild = add_members(guild, [2, 3])
    guild = %{guild | recall: request(targets: [target(2), target(3)])}

    assert {:reply, {:error, :unavailable}, state} =
             GuildServer.handle_call(
               {:recall_reply, 2, guild.recall.id, :unavailable},
               nil,
               guild
             )

    assert [%{id: 3}] = state.recall.targets

    assert_receive {:push, unavailable}
    assert {7, "Two", 2} = open_line(unavailable)
  end

  test "expiry reports unanswered members as unavailable", %{guild: guild} do
    guild = add_members(guild, [2])
    guild = %{guild | recall: request(targets: [target(2)])}

    assert {:noreply, state} = GuildServer.handle_info({:end_recall, guild.recall.id}, guild)
    assert state.recall == nil

    assert_receive {:push, unavailable}
    assert {7, "Two", 2} = open_line(unavailable)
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

  test "the notice packets carry their mode, name, and result" do
    assert {5, "enki", 1} = open_line(Packets.RecallUser.request_sent("enki"))
    assert {5, "enki", 0} = open_line(Packets.RecallUser.member_summoned("enki"))
    assert {7, "enki", 0} = open_line(Packets.RecallUser.member_denied("enki"))
    assert {7, "enki", 2} = open_line(Packets.RecallUser.member_unavailable("enki"))
    assert {7, "enki", 4} = open_line(Packets.RecallUser.member_busy("enki"))

    # the accepter's line carries only the caster's name
    assert <<0x8E, 0x00, 6>> <> rest = Packets.RecallUser.being_summoned("Leader")
    {name, ""} = get_ustring(rest)
    assert name == "Leader"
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
      Enum.reduce(
        ids,
        %{1 => %{character_id: 1, name: "Leader", online?: true, sender_session_pid: self()}},
        fn id, members ->
          Map.put(members, id, %{character_id: id, name: member_name(id), online?: true})
        end
      )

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

  # the caster/member notice layout shared by modes 5 and 7
  defp open_line(packet) do
    <<0x8E, 0x00, payload::binary>> = packet
    {mode, payload} = get_byte(payload)
    {name, payload} = get_ustring(payload)
    {result, ""} = get_byte(payload)

    {mode, name, result}
  end

  defp member_name(id), do: %{2 => "Two", 3 => "Three"}[id]
end
