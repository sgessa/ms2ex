defmodule Ms2ex.GameHandlers.Helper.Recall do
  @moduledoc """
  Shared resolution for summon (recall) prompts: what the summoning member
  contributes to a request, and which group members are promptable.
  """

  alias Ms2ex.Managers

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
  # the character managers.
  def prompt_targets(members, caster) do
    targets =
      members
      |> Enum.reject(&(member_id(&1) == caster.id))
      |> Enum.flat_map(fn member ->
        with true <- Map.get(member, :online?, false),
             {:ok, live} <- Managers.Character.call(member_id(member), :lookup),
             false <- Map.get(live, :dead?, false),
             true <- is_pid(Map.get(live, :field_pid)),
             false <- live.field_pid == caster.field_pid do
          [%{id: live.id, sender_session_pid: live.sender_session_pid}]
        else
          _ -> []
        end
      end)

    if targets == [] do
      {:recall_drop, :no_promptable_members}
    else
      {:ok, targets}
    end
  end

  defp member_id(member), do: Map.get(member, :id) || Map.get(member, :character_id)
end
