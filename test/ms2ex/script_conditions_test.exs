defmodule Ms2ex.ScriptConditionsTest do
  use ExUnit.Case, async: true
  use Mimic

  alias Ms2ex.Managers
  alias Ms2ex.Schema
  alias Ms2ex.ScriptConditions

  @state_id 30

  # an unrestricted condition row as the script documents carry it
  @open %{
    job: [],
    quest_started: %{},
    quest_completed: %{},
    items: [],
    buff: nil,
    meso: nil,
    level: nil,
    achieve_completed: nil,
    death_penalty: false,
    in_guild: false,
    maid: %{
      authority: false,
      expired: true,
      ready_to_pay: true,
      closeness_rank: 0,
      closeness_time: nil,
      mood_time: nil,
      days_before_expired: nil
    },
    wedding: %{
      user_state: nil,
      has_reservation: nil,
      marriage_days: -1,
      hall_state: nil,
      cooling_off: ""
    }
  }

  defp character(attrs \\ %{}) do
    struct(%Schema.Character{id: 1, job: :heavy_gunner, level: 30}, attrs)
  end

  defp met?(fields, character \\ character()) do
    script = %{conditions: %{Integer.to_string(@state_id) => Map.merge(@open, fields)}}
    ScriptConditions.met?(script, @state_id, character)
  end

  defp stub_quests(states) do
    Mimic.stub(Managers.Quest, :get_quest, fn 1, quest_id ->
      case states do
        %{^quest_id => state} -> %Schema.CharacterQuest{quest_id: quest_id, state: state}
        _ -> nil
      end
    end)
  end

  test "a state the conditions block does not list is open" do
    assert ScriptConditions.met?(%{states: %{}}, @state_id, character())
    assert ScriptConditions.met?(%{conditions: %{"40" => @open}}, @state_id, character())
  end

  test "a row with every field unset is open" do
    assert met?(%{})
  end

  test "job lists the allowed job codes" do
    assert met?(%{job: [60, 70]})
    refute met?(%{job: [10, 20]})
  end

  test "quest_started asserts or negates the started state per quest" do
    stub_quests(%{100 => :started, 200 => :completed})

    assert met?(%{quest_started: %{100 => true}})
    refute met?(%{quest_started: %{100 => false}})
    refute met?(%{quest_started: %{200 => true}})
    refute met?(%{quest_started: %{300 => true}})
    assert met?(%{quest_started: %{200 => false, 300 => false}})
  end

  test "quest_completed asserts or negates the completed state per quest" do
    stub_quests(%{100 => :started, 200 => :completed})

    assert met?(%{quest_completed: %{200 => true}})
    refute met?(%{quest_completed: %{200 => false}})
    refute met?(%{quest_completed: %{100 => true}})
    assert met?(%{quest_completed: %{100 => false, 300 => false}})
  end

  test "a state behind a finished quest and its counterpart exclude each other" do
    before_quest = %{quest_completed: %{50_001_533 => false}}
    after_quest = %{quest_started: %{50_001_533 => false}, quest_completed: %{50_001_533 => true}}

    stub_quests(%{})
    assert met?(before_quest)
    refute met?(after_quest)

    stub_quests(%{50_001_533 => :started})
    assert met?(before_quest)
    refute met?(after_quest)

    stub_quests(%{50_001_533 => :completed})
    refute met?(before_quest)
    assert met?(after_quest)
  end

  test "items count the carried stacks of the item against the amount" do
    Mimic.stub(Managers.Inventory, :list_items, fn %Schema.Character{id: 1} ->
      [
        %Schema.Item{item_id: 40_000_000, amount: 2},
        %Schema.Item{item_id: 40_000_000, amount: 1},
        %Schema.Item{item_id: 20_000_045, amount: 9}
      ]
    end)

    assert met?(%{items: [%{item_id: 40_000_000, amount: 3, required: true}]})
    refute met?(%{items: [%{item_id: 40_000_000, amount: 4, required: true}]})
    refute met?(%{items: [%{item_id: 40_000_000, amount: 3, required: false}]})
    assert met?(%{items: [%{item_id: 30_000_000, amount: 1, required: false}]})

    refute met?(%{
             items: [
               %{item_id: 40_000_000, amount: 1, required: true},
               %{item_id: 20_000_045, amount: 1, required: false}
             ]
           })
  end

  test "buff asserts or negates a held buff" do
    Mimic.stub(Managers.Field, :has_buff?, fn %Schema.Character{id: 1}, effect_id ->
      effect_id == 70_000_029
    end)

    assert met?(%{buff: %{value: 70_000_029, required: true}})
    refute met?(%{buff: %{value: 70_000_029, required: false}})
    refute met?(%{buff: %{value: 70_000_030, required: true}})
    assert met?(%{buff: %{value: 70_000_030, required: false}})
  end

  test "meso asserts or negates holding at least the value" do
    Mimic.stub(Managers.Wallet, :find, fn %Schema.Character{id: 1} ->
      %Schema.Wallet{mesos: 5_000}
    end)

    assert met?(%{meso: %{value: 5_000, required: true}})
    refute met?(%{meso: %{value: 5_001, required: true}})
    refute met?(%{meso: %{value: 5_000, required: false}})
    assert met?(%{meso: %{value: 5_001, required: false}})
  end

  test "level asserts or negates having reached the value" do
    assert met?(%{level: %{value: 30, required: true}})
    refute met?(%{level: %{value: 31, required: true}})
    refute met?(%{level: %{value: 30, required: false}})
    assert met?(%{level: %{value: 31, required: false}})
  end

  test "achieve_completed asserts or negates a completed achievement" do
    Mimic.stub(Managers.Achievement, :has_achievement?, fn 1, achievement_id ->
      achievement_id == 23_200_015
    end)

    assert met?(%{achieve_completed: %{value: 23_200_015, required: true}})
    refute met?(%{achieve_completed: %{value: 23_200_015, required: false}})
    refute met?(%{achieve_completed: %{value: 23_200_016, required: true}})
  end

  test "in_guild requires a guild" do
    refute met?(%{in_guild: true})
    assert met?(%{in_guild: true}, character(%{guild_id: 7}))
  end

  test "death_penalty requires a running penalty window" do
    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000 end)

    refute met?(%{death_penalty: true})
    refute met?(%{death_penalty: true}, character(%{death_tick: 999}))
    assert met?(%{death_penalty: true}, character(%{death_tick: 1_000}))
  end

  test "every set field has to hold" do
    stub_quests(%{100 => :started})

    assert met?(%{job: [60], quest_started: %{100 => true}, level: %{value: 30, required: true}})
    refute met?(%{job: [60], quest_started: %{100 => true}, level: %{value: 31, required: true}})
    refute met?(%{job: [10], quest_started: %{100 => true}, level: %{value: 30, required: true}})
  end
end
