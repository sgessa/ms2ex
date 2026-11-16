defmodule Ms2ex.GameHandlers.Helper.Party do
  alias Ms2ex.Managers
  alias Ms2ex.Packets
  alias Ms2ex.Managers.PartyManager
  alias Ms2ex.Managers.PartyServer
  alias Ms2ex.Types

  import Ms2ex.Net.SenderSession, only: [push: 2, run: 2]

  def create_party(session, character, %Ms2ex.Net.Session{character_id: target_id}) do
    case Managers.Character.call(target_id, :lookup) do
      {:ok, target} -> create_party(session, character, target)
      _ -> :ok
    end
  end

  def create_party(session, character, %{party_id: nil} = target) do
    {:ok, party} = PartyManager.create(character)

    character = %{character | party_id: party.id}
    Managers.Character.call(character, {:update, character})

    run(session, fn -> PartyServer.subscribe(party.id) end)

    push(target, Packets.Party.invite(character))
    push(session, Packets.Party.create(party))
  end

  def create_party(session, character, %{party_id: target_party_id} = target) do
    {:ok, target_party} = PartyServer.call(target_party_id, :lookup)

    if Enum.count(target_party.members) == 1 do
      {:ok, party} = PartyManager.create(character)

      character = %{character | party_id: party.id}
      Managers.Character.call(character, {:update, character})

      run(session, fn -> PartyServer.subscribe(party.id) end)
      push(target, Packets.Party.invite(character))
      push(character, Packets.Party.create(party))
    else
      leader = Types.Party.get_leader(target_party)
      push(leader, Packets.Party.join_request(character))
      push(character, Packets.Party.notice(:request_to_join, target))
    end
  end

  def invite_to_party(character, target) do
    with {:ok, party} <- PartyServer.call(character.party_id, :lookup),
         :ok <- leader?(party, character),
         :ok <- target_already_in_party?(character, target) do
      push(target, Packets.Party.invite(character))
    else
      {:error, notice_packet} ->
        push(character, notice_packet)
    end
  end

  defp leader?(party, character) do
    if party.leader_id == character.id do
      :ok
    else
      {:error, Packets.Party.notice(:not_leader, character)}
    end
  end

  defp target_already_in_party?(character, target) do
    case PartyServer.call(target.party_id, :lookup) do
      {:ok, party} ->
        if Enum.count(party.members) > 1 do
          {:error, Packets.Party.notice(:unable_to_invite, character)}
        else
          :ok
        end

      :error ->
        :ok
    end
  end

  # Resolves the character's party id: the struct's party_id when present,
  # else the party manager's record — a relogin starts the character process
  # without the virtual field while the membership survives there. Heals the
  # character process so later readers see the same party.
  def party_id(character) do
    with {:error, _} <- struct_party_id(character),
         {:ok, party_id} <- PartyManager.lookup(character) do
      Managers.Character.call(character, {:update, %{character | party_id: party_id}})
      {:ok, party_id}
    else
      other -> other
    end
  end

  defp struct_party_id(%{party_id: party_id}) when is_integer(party_id), do: {:ok, party_id}
  defp struct_party_id(_character), do: {:error, :no_party}
end
