defmodule Ms2ex.GameHandlers.RecallUser do
  @behaviour Ms2ex.Packets.Spec

  alias Ms2ex.Managers
  alias Ms2ex.Managers.GuildServer
  alias Ms2ex.Managers.PartyServer
  alias Ms2ex.Packets

  import Ms2ex.Packets.PacketReader
  import Ms2ex.Net.SenderSession, only: [push: 2]

  # A member answering a summon prompt: mode 4 carries their accept/decline
  # for a request id; mode 7 is the automatic reply for a prompt that
  # arrived while another one was still open. Party and guild requests
  # share the packet; the request id's sign routes the answer to the owning
  # manager.
  @impl true
  def commands, do: %{reply: 0x4, busy: 0x7}

  @impl true
  def spec(0x4) do
    [request_id: :int, accepted: {:byte, &(&1 == 1)}]
  end

  def spec(0x7) do
    [caster_name: :ustring, _flag: :byte]
  end

  def handle(packet, session) do
    {mode, packet} = get_byte(packet)
    handle_mode(mode, packet, session)
  end

  defp handle_mode(0x4, packet, session) do
    {request_id, packet} = get_int(packet)
    {accepted?, _packet} = get_bool(packet)

    with {:ok, character} <- Managers.Character.call(session.character_id, :lookup),
         {:ok, caster_id} <- resolve_reply(character, request_id, reply_for(character, accepted?)),
         true <- accepted?,
         {:ok, caster} <- Managers.Character.call(caster_id, :lookup),
         :ok <- Managers.Field.summon_to_field(caster, character) do
      push(session, Packets.RecallUser.being_summoned(caster.name))
    else
      _ -> :ok
    end

    session
  end

  defp handle_mode(0x7, packet, session) do
    {caster_name, _packet} = get_ustring(packet)

    # The busy reply names only the caster, so both managers hear it; each
    # ignores it unless the name matches their own pending request.
    case Managers.Character.call(session.character_id, :lookup) do
      {:ok, character} ->
        if is_integer(character.party_id),
          do: PartyServer.cast(character.party_id, {:recall_busy, character.id, caster_name})

        if is_integer(character.guild_id) and character.guild_id > 0,
          do: GuildServer.cast(character.guild_id, {:recall_busy, character.id, caster_name})

      _ ->
        :ok
    end

    session
  end

  defp handle_mode(_mode, _packet, session), do: session

  # A member who died or left their field since the prompt appeared cannot
  # be pulled; their accept answers unavailable instead, so the caster hears
  # it and the target is pruned.
  defp reply_for(character, true) do
    if summonable?(character), do: true, else: :unavailable
  end

  defp reply_for(_character, false), do: false

  defp summonable?(character) do
    not Map.get(character, :dead?, false) and is_pid(Map.get(character, :field_pid))
  end

  # The id's sign routes the answer to the owning manager: party requests
  # carry non-negative ids, guild requests negative ones, so a reply never
  # crosses between the two.
  defp resolve_reply(character, request_id, accepted?) do
    case Packets.RecallUser.request_owner(request_id) do
      :party ->
        PartyServer.call(
          character.party_id,
          {:recall_reply, character.id, request_id, accepted?}
        )

      :guild ->
        GuildServer.call(
          character.guild_id,
          {:recall_reply, character.id, request_id, accepted?}
        )
    end
  end
end
