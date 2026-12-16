defmodule Ms2ex.CharacterPetManagerTest do
  use Ms2ex.DataCase, async: true

  alias Ms2ex.Managers
  alias Ms2ex.Schema
  alias Ms2ex.Types

  @pet_item_id 6_001_001
  @npc_id 23_991_092
  @item_uid 55

  @saved_config %{
    potion_config: [%{index: 0, threshold: 0.5, item_id: 20_000_013}],
    loot_config: %{
      mesos?: true,
      merets?: false,
      other?: true,
      currency?: false,
      equipment?: true,
      consumable?: false,
      gemstone?: true,
      dropped?: false,
      rarity: 3,
      enabled?: true
    }
  }

  setup do
    stub_metadata(%{"pet:#{@pet_item_id}" => %{id: @pet_item_id, npc_id: @npc_id}})

    character = %Schema.Character{
      id: 1,
      name: "PetTester",
      map_id: 1,
      job: :knight,
      level: 10,
      pet: nil
    }

    %{character: character}
  end

  defp pet_item(data) do
    %Schema.Item{
      id: @item_uid,
      item_id: @pet_item_id,
      character_id: 1,
      amount: 1,
      rarity: 1,
      inventory_tab: :pets,
      inventory_slot: 0,
      data: data
    }
  end

  defp summon(character, item) do
    Mimic.stub(Managers.Inventory, :get, fn _character, _uid -> item end)

    Managers.Character.handle_call({:pet_summon, @item_uid}, {self(), make_ref()}, character)
  end

  test "summoning loads the config persisted on the pet item", %{character: character} do
    item = pet_item(%{pet: %{name: "Miso"}, pet_config: @saved_config})

    {:reply, {:ok, _character}, state} = summon(character, item)

    assert state.pet.config == struct(Types.PetConfig, @saved_config)
  end

  test "summoning an item without saved config starts from defaults", %{character: character} do
    item = pet_item(%{pet: %{name: "Miso"}})

    {:reply, {:ok, _character}, state} = summon(character, item)

    assert state.pet.config == Types.PetConfig.new()
  end

  test "config updates persist onto the pet item", %{character: character} do
    item = pet_item(%{pet: %{name: "Miso"}})
    {:reply, {:ok, _character}, state} = summon(character, item)

    Mimic.stub(Managers.Inventory, :update_item, fn _item, %{data: data} ->
      send(self(), {:persisted_config, data})
      :ok
    end)

    potions = [%{index: 1, threshold: 0.75, item_id: 20_000_014}]

    assert {:reply, :ok, state} =
             Managers.Character.handle_call(
               {:pet_update_potion_config, potions},
               {self(), make_ref()},
               state
             )

    assert state.pet.config.potion_config == potions
    assert state.pet.item.data.pet_config.potion_config == potions

    assert_received {:persisted_config, %{pet_config: %{potion_config: ^potions}}}
  end

  test "loot config updates persist onto the pet item", %{character: character} do
    item = pet_item(%{pet: %{name: "Miso"}})
    {:reply, {:ok, _character}, state} = summon(character, item)

    Mimic.stub(Managers.Inventory, :update_item, fn _item, %{data: data} ->
      send(self(), {:persisted_config, data})
      :ok
    end)

    loot = %{
      mesos?: false,
      merets?: true,
      other?: false,
      currency?: true,
      equipment?: false,
      consumable?: true,
      gemstone?: false,
      dropped?: true,
      rarity: 2,
      enabled?: true
    }

    assert {:reply, :ok, state} =
             Managers.Character.handle_call(
               {:pet_update_loot_config, loot},
               {self(), make_ref()},
               state
             )

    assert state.pet.config.loot_config == loot
    assert state.pet.item.data.pet_config.loot_config == loot

    assert_received {:persisted_config, %{pet_config: %{loot_config: ^loot}}}
  end

  test "config updates without a summoned pet leave the character unchanged", %{
    character: character
  } do
    assert {:reply, :ok, ^character} =
             Managers.Character.handle_call(
               {:pet_update_potion_config, []},
               {self(), make_ref()},
               character
             )
  end
end
