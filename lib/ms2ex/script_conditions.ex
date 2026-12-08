defmodule Ms2ex.ScriptConditions do
  @moduledoc """
  Talk-gating conditions of script states (the `conditions` block of a
  `script:<id>` document).

  A state without a condition is open to everyone. Inside a condition an
  unset field (`nil`, an empty list or map, a `false` flag) imposes nothing,
  and a `required: false` entry negates its assertion: the quest must not be
  started, the level must stay below the value, and so on.
  """

  alias Ms2ex.Enums
  alias Ms2ex.Managers
  alias Ms2ex.Schema
  alias Ms2ex.Storage

  @doc "Whether `character` may be shown state `state_id` of `script`."
  @spec met?(map() | nil, integer(), Schema.Character.t()) :: boolean()
  def met?(script, state_id, character) do
    case Storage.Scripts.condition(script, state_id) do
      nil -> true
      condition -> all_met?(condition, character)
    end
  end

  defp all_met?(condition, character) do
    standing?(condition, character) and
      quests?(condition.quest_started, :started, character) and
      quests?(condition.quest_completed, :completed, character) and
      holdings?(condition, character)
  end

  # TODO the maid and wedding requirements are not evaluated: there is no
  # housekeeper or marriage state to check them against
  defp standing?(condition, character) do
    job?(condition.job, character) and
      reaches?(condition.level, fn -> character.level end) and
      guild?(condition.in_guild, character) and
      death_penalty?(condition.death_penalty, character)
  end

  defp holdings?(condition, character) do
    Enum.all?(condition.items, &item?(&1, character)) and
      reaches?(condition.meso, fn -> Managers.Wallet.find(character).mesos end) and
      holds?(condition.buff, &Managers.Field.has_buff?(character, &1)) and
      holds?(
        condition.achieve_completed,
        &Managers.Achievement.has_achievement?(character.id, &1)
      )
  end

  defp job?([], _character), do: true
  defp job?(jobs, character), do: Enums.Job.get_value(character.job) in jobs

  defp guild?(false, _character), do: true
  defp guild?(true, character), do: character.guild_id != 0

  defp death_penalty?(false, _character), do: true
  defp death_penalty?(true, character), do: Managers.Character.Revival.penalty_active?(character)

  defp quests?(quests, state, character) do
    Enum.all?(quests, fn {quest_id, required} ->
      in_state? = quest_state(character, quest_id) == state
      in_state? == required
    end)
  end

  defp quest_state(character, quest_id) do
    case Managers.Quest.get_quest(character.id, quest_id) do
      nil -> :none
      quest -> quest.state
    end
  end

  defp item?(%{item_id: item_id, amount: amount, required: required}, character) do
    held =
      character
      |> Managers.Inventory.list_items()
      |> Enum.filter(&(&1.item_id == item_id))
      |> Enum.reduce(0, &(&1.amount + &2))

    enough? = held >= amount
    enough? == required
  end

  # `required: false` negates the assertion
  defp holds?(nil, _held?), do: true
  defp holds?(%{value: value, required: required}, held?), do: held?.(value) == required

  defp reaches?(nil, _current), do: true

  defp reaches?(%{value: value, required: required}, current) do
    reached? = current.() >= value
    reached? == required
  end
end
