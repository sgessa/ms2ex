defmodule Ms2ex.Managers.PartyServer do
  use GenServer
  use Ms2ex.Managers.Managed, prefix: "party", key: :id

  alias Ms2ex.Packets
  alias Ms2ex.Managers.PartyManager
  alias Ms2ex.Managers.PartySearchServer
  alias Ms2ex.Net
  alias Ms2ex.Types
  alias Phoenix.PubSub

  # Summon request type byte: 0 for party prompts.
  @recall_request_type 0
  # How long a summon request stays pending server-side. The client's own
  # prompt box closes after roughly twenty seconds, so the server window is
  # only a small margin past that; a leader retry inside the window is
  # dropped as recall-in-progress.
  @recall_window_s 25
  @recall_window_ms @recall_window_s * 1000

  def broadcast(nil, _packet), do: :error

  def broadcast(party_id, packet),
    do: PubSub.broadcast(Ms2ex.PubSub, "party:#{party_id}", {:push, packet})

  def broadcast_from(_pid, nil, _packet), do: :error

  def broadcast_from(sender_pid, party_id, packet),
    do: PubSub.broadcast_from(Ms2ex.PubSub, sender_pid, "party:#{party_id}", {:push, packet})

  def call(nil, _message), do: :error

  def record_damage(character, damage) do
    case party_id_for(character) do
      {:ok, party_id} -> cast(party_id, {:record_damage, character.id, damage})
      :error -> :ok
    end
  end

  def subscribe(party_id),
    do: PubSub.subscribe(Ms2ex.PubSub, "party:#{party_id}")

  def unsubscribe(party_id),
    do: PubSub.unsubscribe(Ms2ex.PubSub, "party:#{party_id}")

  def start(leader),
    do: GenServer.start(__MODULE__, leader)

  def init(leader) do
    party = Types.Party.create(leader)
    Process.register(self(), :"party:#{party.id}")
    {:ok, party}
  end

  def handle_call(:lookup, _from, state),
    do: {:reply, {:ok, state}, state}

  def handle_call({:set_dps_mode, enabled?}, _from, state) do
    state = set_dps_mode(state, enabled?)
    {:reply, {:ok, state}, state}
  end

  def handle_call({:set_leader, requestor_id, character_id}, _from, state) do
    cond do
      state.leader_id != requestor_id ->
        {:reply, {:error, :not_leader}, state}

      not Types.Party.in_party?(state, %{id: character_id}) ->
        {:reply, {:error, :not_member}, state}

      true ->
        leader = Types.Party.get_member(state, character_id)
        state = %{state | leader_id: character_id}
        PartySearchServer.cast({:update, state})
        broadcast(state.id, Packets.Party.set_leader(leader))
        {:reply, {:ok, state}, state}
    end
  end

  def handle_call({:member_offline, character}, _from, state) do
    state = cancel_recall_if_caster(state, character)
    state = prune_recall_target(state, character)
    state = update_member(state, character)
    PartySearchServer.cast({:update, state})

    case Enum.find(state.members, & &1.online?) do
      nil ->
        send(self(), :shutdown)
        {:reply, :ok, state}

      member_online ->
        broadcast(state.id, Packets.Party.logout_notice(character))
        state = maybe_find_new_leader(state, character, member_online)
        {:reply, :ok, state}
    end
  end

  def handle_call({:update_member, character}, _from, state) do
    if Types.Party.full?(state) and not Types.Party.in_party?(state, character) do
      {:reply, {:error, :full}, state}
    else
      state = update_member(state, character)
      PartySearchServer.cast({:update, state})

      if !Types.Party.new?(state),
        do: broadcast(state.id, Packets.Party.update_member(character))

      {:reply, {:ok, state}, state}
    end
  end

  def handle_call({:remove_member, character}, _from, state) do
    state = cancel_recall_if_caster(state, character)
    state = prune_recall_target(state, character)
    broadcast(state.id, Packets.Party.member_left(character))
    state = Types.Party.remove_member(state, character)
    PartyManager.unregister(character.id)
    PartySearchServer.cast({:update, state})

    member_online = Enum.find(state.members, & &1.online?)

    if Types.Party.new?(state) or !member_online do
      disband(state)
      {:reply, :ok, state}
    else
      {:reply, :ok, maybe_find_new_leader(state, character, member_online)}
    end
  end

  def handle_call({:kick_member, requestor_id, character_id}, _from, state) do
    cond do
      state.leader_id != requestor_id ->
        {:reply, {:error, :not_leader}, state}

      requestor_id == character_id ->
        {:reply, {:error, :cannot_kick_self}, state}

      is_nil(Types.Party.get_member(state, character_id)) ->
        {:reply, :error, state}

      true ->
        character = Types.Party.get_member(state, character_id)
        broadcast(state.id, Packets.Party.kick(character))

        state = Types.Party.remove_member(state, character)
        PartyManager.unregister(character.id)
        PartySearchServer.cast({:update, state})

        if Types.Party.new?(state),
          do: disband(state)

        {:reply, {:ok, character}, state}
    end
  end

  def handle_call({:start_recall, caster, candidates}, _from, state) do
    cond do
      not Types.Party.in_party?(state, caster) ->
        {:reply, {:error, :not_member}, state}

      not is_nil(state.recall) ->
        {:reply, {:error, :recall_in_progress}, state}

      true ->
        recall_start(state, caster, candidates)
    end
  end

  def handle_call({:recall_reply, character_id, request_id, accepted?}, _from, state) do
    with %{id: ^request_id, summoner: summoner, targets: targets} = recall <- state.recall,
         %{} = member when member.id == summoner.id <- Types.Party.get_member(state, summoner.id),
         true <- Map.get(member, :online?, false),
         true <- Enum.any?(targets, &(&1.id == character_id)) do
      reply_recall(state, recall, summoner, character_id, accepted?)
    else
      _ -> {:reply, {:error, :no_recall}, state}
    end
  end

  defp reply_recall(state, recall, summoner, character_id, true) do
    targets = Enum.reject(recall.targets, &(&1.id == character_id))
    state = %{state | recall: %{recall | targets: targets}}

    notify_member_event(state, summoner.id, character_id, &Packets.RecallUser.member_summoned/1)

    if Enum.empty?(targets) do
      {:reply, {:ok, summoner.id}, %{state | recall: nil}}
    else
      {:reply, {:ok, summoner.id}, state}
    end
  end

  defp reply_recall(state, _recall, summoner, character_id, false) do
    # the matched request is left untouched apart from pruning the decliner
    state = prune_recall_target(state, %{id: character_id})

    notify_member_event(state, summoner.id, character_id, &Packets.RecallUser.member_denied/1)

    {:reply, {:error, :declined}, state}
  end

  # A member who accepted but cannot be pulled (they died or left their
  # field since the prompt appeared) is pruned and reported unavailable.
  defp reply_recall(state, _recall, summoner, character_id, :unavailable) do
    state = prune_recall_target(state, %{id: character_id})

    notify_member_event(
      state,
      summoner.id,
      character_id,
      &Packets.RecallUser.member_unavailable/1
    )

    {:reply, {:error, :unavailable}, state}
  end

  def handle_cast({:start_vote_kick, requestor, target_id}, %{vote_kick: nil} = state) do
    target = Types.Party.get_member(state, target_id)
    voters = Enum.reject(state.members, &(&1.id == target_id))

    cond do
      is_nil(target) ->
        {:noreply, state}

      not Types.Party.in_party?(state, requestor) ->
        {:noreply, state}

      requestor.id == target_id ->
        {:noreply, state}

      true ->
        vote = %{
          id: make_ref(),
          initiator_id: requestor.id,
          target: target,
          voters: Enum.map(voters, & &1.id),
          approvals: [requestor.id],
          disapprovals: [],
          votes_needed: ceil(Enum.count(voters) / 2)
        }

        packet = Packets.Party.start_vote(vote)

        for member <- voters,
            Map.get(member, :online?, false),
            is_pid(Map.get(member, :sender_session_pid)) do
          Ms2ex.Net.SenderSession.push(member.sender_session_pid, packet)
        end

        Process.send_after(self(), {:end_vote_kick, vote.id}, 20_000)
        {:noreply, %{state | vote_kick: vote}}
    end
  end

  def handle_cast({:start_vote_kick, _requestor, _target_id}, state), do: {:noreply, state}

  def handle_cast(:start_ready_check, state) do
    if Types.Party.ready_check_in_progress?(state) do
      {:noreply, state}
    else
      broadcast(state.id, Packets.Party.start_ready_check(state))
      Process.send_after(self(), :end_ready_check, 20_000)
      {:noreply, state}
    end
  end

  def handle_cast({:ready_check, character, response}, state) do
    state = %{state | ready_check: [character.id | state.ready_check]}
    broadcast(state.id, Packets.Party.ready_check(character, response))

    if Enum.count(state.members) == Enum.count(state.ready_check) do
      broadcast(state.id, Packets.Party.end_ready_check())
      {:noreply, %{state | ready_check: []}}
    else
      {:noreply, state}
    end
  end

  def handle_cast({:vote_kick, character, response}, %{vote_kick: vote} = state) do
    cond do
      not Enum.member?(vote.voters, character.id) ->
        {:noreply, state}

      Enum.member?(vote.approvals, character.id) or Enum.member?(vote.disapprovals, character.id) ->
        {:noreply, state}

      true ->
        vote =
          if response do
            %{vote | approvals: [character.id | vote.approvals]}
          else
            %{vote | disapprovals: [character.id | vote.disapprovals]}
          end

        broadcast(state.id, Packets.Party.ready_check(character, response))
        handle_vote_result(state, vote)
    end
  end

  def handle_cast({:vote_kick, _character, _response}, state), do: {:noreply, state}

  def handle_cast({:set_dps_mode, enabled?}, state) do
    {:noreply, set_dps_mode(state, enabled?)}
  end

  def handle_cast({:record_damage, character_id, damage}, state) when damage > 0 do
    if state.dps_enabled? do
      dps_damage = Map.update(state.dps_damage, character_id, damage, &(&1 + damage))
      {:noreply, %{state | dps_damage: dps_damage}}
    else
      {:noreply, state}
    end
  end

  def handle_cast({:record_damage, _character_id, _damage}, state), do: {:noreply, state}

  # A member with an open prompt auto-replied busy for an older prompt.
  def handle_cast({:recall_busy, character_id, caster_name}, state) do
    case state.recall do
      %{summoner: %{name: name, id: summoner_id}} when name == caster_name ->
        state = prune_recall_target(state, %{id: character_id})

        notify_member_event(state, summoner_id, character_id, &Packets.RecallUser.member_busy/1)

        {:noreply, state}

      _ ->
        {:noreply, state}
    end
  end

  def handle_info(:end_ready_check, state) do
    if Enum.count(state.members) != Enum.count(state.ready_check) do
      for m <- state.members, !Enum.member?(state.ready_check, m.id) do
        broadcast(state.id, Packets.Party.ready_check(m, false))
      end

      broadcast(state.id, Packets.Party.end_ready_check())

      {:noreply, %{state | ready_check: []}}
    else
      {:noreply, state}
    end
  end

  def handle_info(:dps_tick, %{dps_enabled?: true} = state) do
    broadcast(state.id, Packets.DpsStat.bytes(state))
    Process.send_after(self(), :dps_tick, 1_000)
    {:noreply, state}
  end

  def handle_info(:dps_tick, state), do: {:noreply, state}

  def handle_info({:end_vote_kick, vote_id}, %{vote_kick: %{id: vote_id}} = state) do
    broadcast(state.id, Packets.Party.end_vote())
    {:noreply, %{state | vote_kick: nil}}
  end

  def handle_info({:end_vote_kick, _vote_id}, state), do: {:noreply, state}

  def handle_info(
        {:end_recall, recall_id},
        %{recall: %{id: recall_id, summoner: summoner, targets: targets}} = state
      ) do
    # prompt boxes close themselves client-side after roughly twenty
    # seconds; expiry retires the pending request and reports the members
    # who never answered as unavailable
    for target <- targets do
      notify_member_event(state, summoner.id, target.id, &Packets.RecallUser.member_unavailable/1)
    end

    {:noreply, %{state | recall: nil}}
  end

  def handle_info({:end_recall, _stale_timer}, state), do: {:noreply, state}

  def handle_info(:shutdown, state) do
    {:stop, :normal, state}
  end

  # The client compares the deadline against its server-time clock (unix
  # seconds, synced via the time-sync packet). A deadline in another unit
  # reads as already expired and the prompt closes instantly.
  # Candidates were resolved live by the caster's session; only members still
  # in the party at this point get a prompt.
  defp recall_start(state, caster, candidates) do
    # The session passes only the caster fields the recall needs (id, name,
    # map id) and each target's session pid; full character structs never
    # cross into party state.
    targets = Enum.filter(candidates, &Types.Party.in_party?(state, &1))

    if Enum.empty?(targets) do
      {:reply, {:error, :no_targets}, state}
    else
      recall = %{
        id: Packets.RecallUser.new_request_id(:party),
        summoner: %{id: caster.id, name: caster.name},
        targets: targets,
        type: @recall_request_type
      }

      for member <- targets do
        packet = Packets.RecallUser.request(recall.type, caster.name, recall.id)
        Net.SenderSession.push(member.sender_session_pid, packet)

        notify_member_event(state, caster.id, member.id, &Packets.RecallUser.request_sent/1)
      end

      Process.send_after(self(), {:end_recall, recall.id}, @recall_window_ms)
      {:reply, {:ok, recall}, %{state | recall: recall}}
    end
  end

  # The caster's per-member lines for their own request: progress and
  # refusal notices pushed straight to the caster's session. A caster who
  # left or went offline, or a member whose name the party no longer knows,
  # simply gets no line.
  defp notify_member_event(state, summoner_id, member_id, builder) do
    with %{} = caster <- Types.Party.get_member(state, summoner_id),
         true <- Map.get(caster, :online?, false),
         %{} = member <- Types.Party.get_member(state, member_id) do
      Net.SenderSession.push(caster.sender_session_pid, builder.(member.name))
    else
      _ -> :ok
    end
  end

  # A prompt is pointless once its holder leaves the party, is kicked, or
  # goes offline; drop them from the targets and clear an emptied recall.
  defp prune_recall_target(state, character) do
    case state.recall do
      %{targets: targets} = recall ->
        targets = Enum.reject(targets, &(&1.id == character.id))

        if Enum.empty?(targets) do
          %{state | recall: nil}
        else
          %{state | recall: %{recall | targets: targets}}
        end

      nil ->
        state
    end
  end

  # When the caster leaves the party or logs out while prompts are up, the
  # remaining prompts are meaningless; the member's boxes close themselves.
  defp cancel_recall_if_caster(state, character) do
    case state.recall do
      %{summoner: summoner} when summoner.id == character.id ->
        %{state | recall: nil}

      _ ->
        state
    end
  end

  defp update_member(party, member) do
    if Types.Party.in_party?(party, member) do
      Types.Party.update_member(party, member)
    else
      PartyManager.register(party, member)
      Types.Party.add_member(party, member)
    end
  end

  defp party_id_for(%{party_id: party_id}) when is_integer(party_id), do: {:ok, party_id}
  defp party_id_for(character), do: PartyManager.lookup(character)

  defp handle_vote_result(state, vote) do
    cond do
      Enum.count(vote.approvals) >= vote.votes_needed ->
        state = kick_voted_member(state, vote.target)
        broadcast(state.id, Packets.Party.end_vote())
        {:noreply, %{state | vote_kick: nil}}

      Enum.count(vote.approvals) + Enum.count(vote.disapprovals) >= Enum.count(vote.voters) ->
        broadcast(state.id, Packets.Party.end_vote())
        {:noreply, %{state | vote_kick: nil}}

      true ->
        {:noreply, %{state | vote_kick: vote}}
    end
  end

  defp set_dps_mode(state, enabled?) do
    reset? = enabled? and not state.dps_enabled?
    state = %{state | dps_enabled?: enabled?}
    state = if reset?, do: %{state | dps_damage: %{}}, else: state

    if enabled?, do: send(self(), :dps_tick)

    state
  end

  defp kick_voted_member(state, target) do
    broadcast(state.id, Packets.Party.kick(target))

    if Map.get(target, :online?, false) and is_pid(Map.get(target, :sender_session_pid)),
      do: send(target.sender_session_pid, {:kick_party, state.id, target})

    state = prune_recall_target(state, target)
    state = Types.Party.remove_member(state, target)
    PartyManager.unregister(target.id)
    PartySearchServer.cast({:update, state})

    case Enum.find(state.members, &Map.get(&1, :online?, false)) do
      nil -> state
      new_leader -> maybe_find_new_leader(state, target, new_leader)
    end
  end

  defp maybe_find_new_leader(party, character, new_leader) when character.id == party.leader_id do
    broadcast(party.id, Packets.Party.set_leader(new_leader))
    party = %{party | leader_id: new_leader.id}
    PartySearchServer.cast({:update, party})
    party
  end

  defp maybe_find_new_leader(party, _character, _new_leader), do: party

  defp disband(party) do
    case PartySearchServer.call({:lookup_by_party, party.id}) do
      nil -> :ok
      listing -> PartySearchServer.call({:remove, listing.id})
    end

    send(self(), :shutdown)

    for m <- party.members, m.online? do
      send(m.sender_session_pid, {:disband_party, m})
    end
  end
end
