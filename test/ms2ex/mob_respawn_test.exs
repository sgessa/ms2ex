defmodule Ms2ex.MobRespawnTest do
  use Ms2ex.DataCase, async: true

  alias Ms2ex.Managers.Field
  alias Ms2ex.Managers.Field.Npc

  @mob_id 23_991_090
  @alt_mob_id 23_991_091
  @pet_mob_id 23_991_092
  @pet_item_id 6_100_001
  @attacker %Ms2ex.Schema.Character{id: 1, name: "Testy"}
  @cooldown_s 10
  @lethal_dmg 2000

  # minimal metadata fixture so the test runs without the game-data store
  @npc_metadata %{
    basic: %{friendly: 0, class: 0, level: 10},
    stat: %{stats: %{health: 1000, attack_speed: 100}}
  }

  setup do
    stub_metadata(%{
      "npc:#{@mob_id}" => @npc_metadata,
      "npc:#{@alt_mob_id}" => @npc_metadata,
      "npc:#{@pet_mob_id}" => @npc_metadata,
      "pet:#{@pet_item_id}" => %{id: @pet_item_id, npc_id: @pet_mob_id},
      "pet_npc:#{@pet_mob_id}" => %{pet_id: @pet_item_id}
    })

    :ok
  end

  defp base_state do
    %{
      npcs: %{},
      npc_spawns: %{},
      players: %{},
      pets: %{},
      topic: "test-topic",
      map_id: nil,
      local_id_counter: 50_000_000
    }
  end

  defp spawn_doc(cooldown \\ @cooldown_s) do
    %{
      npc_ids: [@mob_id, @mob_id],
      regen_check_time: cooldown,
      population: 2,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 101
    }
  end

  # the mob is a pet npc: every cycle stages a wild pet instead of a mob
  defp pet_spawn_doc do
    %{
      npc_ids: [@pet_mob_id],
      regen_check_time: @cooldown_s,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 102
    }
  end

  # event spawn points (script-summoned mobs, e.g. the soulbinder fight)
  defp event_spawn_doc do
    %{
      npc_ids: [@mob_id],
      regen_check_time: @cooldown_s,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 701,
      on_field_create: true,
      is_event: true
    }
  end

  defp load_spawn(state, doc) do
    state = Npc.load_spawn(state, doc, doc.npc_ids)
    tick(state)
  end

  defp kill(state, object_id) do
    {:reply, {:ok, _mob}, state} =
      Field.handle_call({:inflict_dmg, @attacker, %{dmg: @lethal_dmg}, object_id}, nil, state)

    state
  end

  defp kill_all(state) do
    state.npcs
    |> Map.keys()
    |> Enum.reduce(state, fn oid, state -> kill(state, oid) end)
  end

  defp tick(state) do
    {:noreply, state} = Field.handle_info(:tick_npcs, state)
    state
  end

  defp alive(state), do: Enum.count(state.npcs, fn {_oid, npc} -> not npc.dead? end)

  defp spawn_state(state), do: state.npc_spawns |> Map.values() |> hd()

  test "the first cycle fills the population" do
    state = load_spawn(base_state(), spawn_doc())
    spawn = spawn_state(state)

    assert map_size(state.npcs) == 2
    assert length(spawn.spawned_mobs) == 2
    assert Enum.all?(state.npcs, fn {_oid, npc} -> npc.spawn_point_id == spawn.spawn_point_id end)
    assert spawn.spawn_tick == :infinity
  end

  test "a wild pet leaving re-arms the spawn cycle" do
    state = load_spawn(base_state(), pet_spawn_doc())
    spawn_id = spawn_state(state).spawn_point_id

    # the pet-npc spawn stages a wild pet, not a mob
    assert map_size(state.npcs) == 0
    assert length(spawn_state(state).spawned_pets) == 1
    assert spawn_state(state).spawn_tick == :infinity

    # the pet is captured or abandoned: its slot frees and the cycle re-arms
    # like a mob death does — a pet-only point otherwise fills once per field
    [pet] = Map.values(state.pets)
    state = Field.despawn_wild_pets(state, [pet])
    spawn = spawn_state(state)

    assert spawn.spawned_pets == []
    assert map_size(state.pets) == 0
    assert_in_delta(spawn.spawn_tick - Ms2ex.sync_ticks(), @cooldown_s * 1000, 100)

    # once the cooldown elapses, a new pet rolls
    now = Ms2ex.sync_ticks()
    state = put_in(state, [:npc_spawns, spawn_id], %{spawn | spawn_tick: now - 1})
    state = tick(state)

    assert map_size(state.pets) == 1
    assert length(spawn_state(state).spawned_pets) == 1
    assert spawn_state(state).spawn_tick == :infinity
  end

  test "event spawn points are one-shot script summons" do
    # a script summons them via spawn_monster, never on field create —
    # whatever the on-create flag says — and they never come back
    state = load_spawn(base_state(), event_spawn_doc())
    assert alive(state) == 0

    state = Npc.trigger_spawn(state, 701)
    assert alive(state) == 1

    state = kill_all(state)
    state = tick(state)

    assert alive(state) == 0
    spawn = spawn_state(state)
    assert spawn.spawned_mobs == []
    assert spawn.spawn_tick == :infinity
  end

  test "wiping the spawn schedules one respawn after the cooldown" do
    state = load_spawn(base_state(), spawn_doc())
    spawn_id = spawn_state(state).spawn_point_id

    state = kill_all(state)
    spawn = spawn_state(state)

    assert spawn.spawned_mobs == []
    assert is_integer(spawn.spawn_tick)
    assert_in_delta(spawn.spawn_tick - Ms2ex.sync_ticks(), @cooldown_s * 1000, 100)

    # cooldown has not elapsed yet: nothing respawns
    state = tick(state)
    assert alive(state) == 0

    # once the cooldown elapses, the population refills
    now = Ms2ex.sync_ticks()
    state = put_in(state, [:npc_spawns, spawn_id], %{spawn | spawn_tick: now - 1})
    state = tick(state)

    assert alive(state) == 2
    assert length(spawn_state(state).spawned_mobs) == 2
    assert spawn_state(state).spawn_tick == :infinity
  end

  test "a partial kill schedules the respawn at twice the cooldown" do
    state = load_spawn(base_state(), spawn_doc())
    [oid | _rest] = spawn_state(state).spawned_mobs

    state = kill(state, oid)
    spawn = spawn_state(state)

    assert length(spawn.spawned_mobs) == 1

    assert_in_delta(spawn.spawn_tick - Ms2ex.sync_ticks(), @cooldown_s * 2000, 100)
  end

  test "an earlier scheduled respawn wins over a later wipe" do
    state = load_spawn(base_state(), spawn_doc())
    [oid1, oid2] = spawn_state(state).spawned_mobs

    # first death schedules at 2x cooldown, second death (full wipe) should
    # pull the cycle in to the plain cooldown
    state = kill(state, oid1)
    state = kill(state, oid2)

    assert_in_delta(
      spawn_state(state).spawn_tick - Ms2ex.sync_ticks(),
      @cooldown_s * 1000,
      100
    )
  end

  test "a zero cooldown spawn never respawns" do
    state = load_spawn(base_state(), spawn_doc(0))
    state = kill_all(state)
    spawn = spawn_state(state)

    assert spawn.spawned_mobs == []
    assert spawn.spawn_tick == :infinity

    state = tick(state)
    assert alive(state) == 0
  end

  test "the spawn roll is weighted over the pool" do
    doc = %{
      npc_ids: [@mob_id, @alt_mob_id],
      weights: [1, 0],
      regen_check_time: @cooldown_s,
      population: 3,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 401
    }

    state = load_spawn(base_state(), doc)

    # the zero-weight candidate never spawns; the population comes from the
    # weighted candidate alone
    assert map_size(state.npcs) == 3
    assert Enum.all?(state.npcs, fn {_oid, npc} -> npc.npc.id == @mob_id end)
  end

  test "friendly spawn points load eagerly and never run spawn cycles" do
    doc = %{
      npc_list: [%{npc_id: @mob_id, count: 1}],
      regen_check_time: 0,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 201,
      on_field_create: true
    }

    state = Npc.load_spawn(base_state(), doc, [doc.npc_list |> hd() |> Map.get(:npc_id)])
    spawn = spawn_state(state)

    # story npcs track their own spawned list, not the mob respawn cycle
    refute Map.has_key?(spawn, :spawn_tick)
    assert length(spawn.spawned_npcs) == 1
    assert map_size(state.npcs) == 1
  end

  test "friendly spawns without on_field_create wait for a script" do
    doc = %{
      npc_list: [%{npc_id: @mob_id, count: 1}],
      regen_check_time: 0,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 202,
      on_field_create: false
    }

    state = Npc.load_spawn(base_state(), doc, [doc.npc_list |> hd() |> Map.get(:npc_id)])
    spawn = spawn_state(state)

    assert spawn.spawned_npcs == []
    assert state.npcs == %{}
  end

  # maps with trigger scripts do not blanket-defer spawns: only event points
  # wait for a script — plain story npcs (quest turn-in givers on scripted
  # maps) still load eagerly
  test "plain story npcs load eagerly even when the map runs scripts" do
    doc = %{
      npc_list: [%{npc_id: @mob_id, count: 1}],
      regen_check_time: 0,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 202,
      on_field_create: true
    }

    state =
      base_state()
      |> Map.put(:script_controlled_npcs, true)
      |> Npc.load_spawn(doc, [doc.npc_list |> hd() |> Map.get(:npc_id)])

    assert length(spawn_state(state).spawned_npcs) == 1
    assert map_size(state.npcs) == 1
  end

  test "friendly event spawn points are one-shot script summons" do
    doc = %{
      npc_list: [%{npc_id: @mob_id, count: 1}],
      regen_check_time: 0,
      population: 1,
      position: %{x: 0.0, y: 0.0, z: 0.0},
      rotation: %{x: 0.0, y: 0.0, z: 0.0},
      spawn_point_id: 301,
      on_field_create: true,
      is_event: true
    }

    state = Npc.load_spawn(base_state(), doc, [doc.npc_list |> hd() |> Map.get(:npc_id)])

    assert state.npcs == %{}

    # the script's spawn_monster action summons the staged point
    state = Npc.trigger_spawn(state, 301)

    assert length(spawn_state(state).spawned_npcs) == 1
    assert map_size(state.npcs) == 1
  end
end
