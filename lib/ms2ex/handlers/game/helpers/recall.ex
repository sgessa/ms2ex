defmodule Ms2ex.GameHandlers.Helper.Recall do
  @moduledoc """
  Shared resolution for summon (recall) prompts: what the summoning member
  contributes to a request, and which group members are promptable.
  """

  alias Ms2ex.Managers
  alias Ms2ex.Net
  alias Ms2ex.Packets
  alias Ms2ex.Storage

  # The client disables its own recall button on maps whose cash-call
  # services prohibit it; the server drops requests from such maps outright.
  def map_allows_recall(character) do
    if Storage.Maps.recall_allowed?(character.map_id) do
      :ok
    else
      {:recall_drop, :map_forbids_recall}
    end
  end

  # A second request while one is pending only hits the 25s window, but it
  # would still burn a scroll; checked before anything is consumed or
  # charged. Works for both party and guild state — each carries `recall`.
  def recall_not_pending(state) do
    if is_nil(state.recall), do: :ok, else: {:recall_drop, :request_pending}
  end

  # The fields of the summoning member that the party/guild manager needs
  # to run a recall; full character structs never cross into manager state.
  def recall_caster(character) do
    %{id: character.id, name: character.name, map_id: character.map_id}
  end

  # A follow prompt goes to every live member of the summoner's group on a
  # different field: online, not dead, in a field, and not already on the
  # caster's field. Members may be party-shaped (id) or guild-shaped
  # (character_id). Resolved here so the manager receives only what it
  # needs (member id and session pid); the session process can safely call
  # the character managers. Online members the prompt cannot reach — dead,
  # between fields, or already standing with the caster — are reported to
  # the caster as unavailable, so a summon nobody can answer is never
  # silent.
  def prompt_targets(members, caster) do
    targets =
      members
      |> Enum.reject(&(member_id(&1) == caster.id))
      |> Enum.flat_map(&resolve_member(&1, caster))

    if targets == [] do
      {:recall_drop, :no_promptable_members}
    else
      {:ok, targets}
    end
  end

  defp resolve_member(member, caster) do
    with true <- Map.get(member, :online?, false),
         {:ok, live} <- Managers.Character.call(member_id(member), :lookup) do
      member_entry(live, caster)
    else
      _ -> []
    end
  end

  # A promptable member contributes their id and session pid; an online
  # member who cannot be prompted is reported to the caster instead.
  defp member_entry(live, caster) do
    if promptable?(live, caster) do
      [%{id: live.id, sender_session_pid: live.sender_session_pid}]
    else
      report_unavailable(caster, live.name)
      []
    end
  end

  defp promptable?(live, caster) do
    not Map.get(live, :dead?, false) and is_pid(Map.get(live, :field_pid)) and
      live.field_pid != caster.field_pid
  end

  defp report_unavailable(caster, member_name) do
    Net.SenderSession.push(
      caster.sender_session_pid,
      Packets.RecallUser.member_unavailable(member_name)
    )
  end

  defp member_id(member), do: Map.get(member, :id) || Map.get(member, :character_id)
end
