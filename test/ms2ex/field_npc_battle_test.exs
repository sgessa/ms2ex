defmodule Ms2ex.FieldNpcBattleTest do
  use Ms2ex.DataCase, async: true

  # synthetic mesh-set binaries (regenerable with the crate's
  # gen_fixtures binary): an open 40x40 floor, and a main island with a
  # detached one
  @open File.read!("test/fixtures/navmesh/open.mset")
  @islands File.read!("test/fixtures/navmesh/islands.mset")

  alias Ms2ex.Managers
  alias Ms2ex.Managers.Field.Npc.Battle
  alias Ms2ex.Managers.Field.Npc
  alias Ms2ex.Types

  @sight 500
  @last_sight 2000

  defp mob_metadata(overrides \\ []) do
    Map.merge(
      %{
        basic: %{friendly: 0, class: 0, level: 10},
        stat: %{stats: %{health: 1000, movement_speed: 100}},
        model: %{name: "TestMob"},
        capsule: %{radius: 50, height: 150},
        action: %{walk_speed: 100, run_speed: 300},
        distance: distance_metadata(),
        skill: []
      },
      Map.new(overrides)
    )
  end

  defp distance_metadata(overrides \\ []) do
    Map.merge(
      %{
        sight: @sight,
        sight_height_up: 300,
        sight_height_down: 100,
        last_sight_radius: @last_sight,
        last_sight_height_up: 400,
        last_sight_height_down: 200
      },
      Map.new(overrides)
    )
  end

  defp friendly_metadata do
    %{basic: %{friendly: 1, class: 0, level: 1}, stat: %{stats: %{health: 100}}}
  end

  defp mob(overrides \\ []) do
    metadata = mob_metadata()

    base = %{
      object_id: 50_000_001,
      spawn_point_id: 1,
      npc: Types.Npc.new(%{id: 22_000_000, metadata: metadata}),
      position: %Types.Coord{x: 0, y: 0, z: 0},
      rotation: %Types.Coord{x: 0, y: 0, z: 0},
      field: self(),
      # deterministic position: zero radius spawns exactly where placed
      spawn_radius: 0,
      # due immediately unless a test overrides it
      next_target_scan_at: 0
    }

    Types.FieldNpc.new(Map.merge(base, Map.new(overrides)))
  end

  defp mob_with_metadata(metadata, overrides \\ []) do
    overrides
    |> Keyword.put(:npc, Types.Npc.new(%{id: 22_000_000, metadata: metadata}))
    |> mob()
  end

  defp friendly_npc do
    metadata = friendly_metadata()

    Types.FieldNpc.new(%{
      object_id: 50_000_002,
      spawn_point_id: 2,
      npc: Types.Npc.new(%{id: 11_000_000, metadata: metadata}),
      position: %Types.Coord{x: 0, y: 0, z: 0},
      rotation: %Types.Coord{x: 0, y: 0, z: 0},
      field: self()
    })
  end

  # the field tracks players by character id -> object id plus their live
  # synced positions
  defp field_with_player_at(x, y, z \\ 0.0) do
    position = %Types.Coord{x: x, y: y, z: z}
    %{players: %{1 => 900}, player_positions: %{1 => %{position: position, job_code: nil}}}
  end

  setup do
    stub_metadata(%{})
    :ok
  end

  test "friendly npcs never engage" do
    npc = friendly_npc()
    state = field_with_player_at(100, 100)

    assert {npc2, []} = Battle.tick(npc, state, 10_000)
    assert npc2 == npc
  end

  test "a player inside the sight band gets engaged by the proximity scan" do
    npc = mob()
    state = field_with_player_at(300, 0)

    {npc, _} = Battle.tick(npc, state, 10_000)
    assert npc.battle
    assert npc.battle.target_id == 1
    assert npc.battle.target_object_id == 900
    assert npc.send_control?
  end

  test "a player outside the sight band is not engaged" do
    npc = mob()
    state = field_with_player_at(@sight + 100, 0)

    {npc, _} = Battle.tick(npc, state, 10_000)
    refute npc.battle
    assert npc.next_target_scan_at > 10_000
  end

  test "the scan respects the sight height band" do
    metadata = mob_metadata(distance: distance_metadata(sight_height_up: 50))
    npc = mob_with_metadata(metadata)

    # player 100 units above the mob: outside the 50-unit up band
    state = field_with_player_at(100, 0, 100.0)

    refute elem(Battle.tick(npc, state, 10_000), 0).battle
  end

  test "an engaged mob drops a target that left the field" do
    npc = aggroed_mob()
    empty_state = %{players: %{}, player_positions: %{}}

    {npc, _} = Battle.tick(npc, empty_state, 10_000)
    refute npc.battle
    assert npc.velocity == {0, 0, 0}
    assert npc.send_control?
  end

  test "an engaged mob drops a target beyond the last-sight radius" do
    npc = aggroed_mob()
    state = field_with_player_at(@last_sight + 100, 0)

    refute elem(Battle.tick(npc, state, 10_000), 0).battle
  end

  test "hit-aggro holds a target beyond last-sight for the engagement window" do
    npc = mob()
    state = field_with_player_at(9_999, 0)

    # sniped from far outside sight: the attacker is held for 5s
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    assert elem(Battle.tick(npc, state, 1_000), 0).battle

    # once the window passes, the normal last-sight drop applies
    refute elem(Battle.tick(npc, state, 6_000), 0).battle
  end

  test "a scan-acquired target drops on leaving the band with no hold window" do
    npc = mob()
    state = field_with_player_at(300, 0)

    # engaged by the proximity scan at now = 10_000
    {npc, _} = Battle.tick(npc, state, 10_000)
    assert npc.battle

    # the player escapes the last-sight band: dropped immediately, no hold
    escaped = field_with_player_at(@last_sight + 100, 0)
    refute elem(Battle.tick(npc, escaped, 10_060), 0).battle
  end

  test "the scan deadline seeds from the tick base, not a constant" do
    # deadlines must live on Ms2ex.sync_ticks/0's normalized base: a
    # constant 0 compared against the raw clock never fires (the raw BEAM
    # base can sit below zero), which silently killed sight aggro
    metadata = mob_metadata()

    npc =
      Types.FieldNpc.new(%{
        object_id: 50_000_050,
        spawn_point_id: 1,
        npc: Types.Npc.new(%{id: 22_000_000, metadata: metadata}),
        position: %Types.Coord{x: 0, y: 0, z: 0},
        rotation: %Types.Coord{x: 0, y: 0, z: 0},
        field: self(),
        spawn_radius: 0
      })

    now = Ms2ex.sync_ticks()

    assert npc.next_target_scan_at != 0
    assert npc.next_target_scan_at >= now - 10
  end

  test "an engaged mob keeps a target that stays inside the last-sight radius" do
    npc = aggroed_mob()
    state = field_with_player_at(@last_sight - 100, 0)

    assert elem(Battle.tick(npc, state, 10_000), 0).battle
  end

  test "hit-aggro engages the attacker immediately" do
    npc = mob()
    attacker = %Ms2ex.Schema.Character{id: 7, object_id: 700, name: "Testy"}

    npc = Battle.aggro(npc, attacker, 10_000)
    assert npc.battle
    assert npc.battle.target_id == 7
    assert npc.battle.target_object_id == 700
    assert npc.send_control?
  end

  test "hit-aggro ignores dead mobs and friendly npcs" do
    attacker = %Ms2ex.Schema.Character{id: 7, object_id: 700}

    dead = %{mob() | dead?: true}
    assert Battle.aggro(dead, attacker, 10_000).battle == nil

    assert Battle.aggro(friendly_npc(), attacker, 10_000).battle == nil
  end

  test "chasing closes distance over ticks and stops inside the stop range" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    # mob at the mesh corner, player 1500 units east: the mob runs along the
    # flat mesh and stops inside its melee stop range (capsule radius 50 + 80)
    npc = mob(map_id: map_id)
    state = field_with_player_at(1500, 0)

    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    {npc, _state} =
      Enum.reduce(1..400, {npc, state}, fn i, {npc, state} ->
        {npc, hits} = Battle.tick(npc, state, i * 100)
        # the second element is always the list of hit events, even on
        # mid-path ticks that only advance the run
        assert is_list(hits)
        {npc, state}
      end)

    assert npc.battle
    assert npc.position.x > 1000, "mob should have crossed most of the distance"

    distance = 1500 - npc.position.x
    assert distance >= 0, "mob should not walk through its target"
    assert distance <= npc.battle.stop_range * 1.5
    assert npc.velocity == {0, 0, 0}
  end

  test "chase steps track real elapsed time across mid-path ticks" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    # run speed 300: each 100ms tick advances 30 units; a dropped battle map
    # (stale last_move_at) would balloon the step to the 200ms clamp instead
    npc = mob(map_id: map_id)
    state = field_with_player_at(1400, 0)

    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 100)
    assert npc.battle

    {npc, _} = Battle.tick(npc, state, 200)
    assert npc.velocity != {0, 0, 0}
    assert_in_delta(npc.position.x, 30.0, 0.5)

    {npc, _} = Battle.tick(npc, state, 300)
    assert_in_delta(npc.position.x, 60.0, 0.5)

    {npc, _} = Battle.tick(npc, state, 400)
    assert_in_delta(npc.position.x, 90.0, 0.5)
    assert npc.battle.last_move_at == 400
  end

  test "a chasing mob never stands while clearly out of range" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    npc = mob(map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # the player hops back and forth across the mesh; whenever the mob is
    # clearly outside its stop range (past the resume margin) it must be
    # moving — a stand tick mid-chase makes the client flicker the walk
    # animation
    {_npc, stutter_ticks} =
      Enum.reduce_while(1..120, {npc, 0}, fn i, {npc, stutter} ->
        player_x = if rem(i, 10) < 5, do: 3000, else: 1000
        state = field_with_player_at(player_x, -i * 20)
        {npc, _hits} = Battle.tick(npc, state, i * 100)

        # the mob may leash home mid-test; that is not a stand
        if npc.battle == nil do
          {:halt, {npc, stutter}}
        else
          player = state.player_positions[1].position

          d2 =
            :math.pow(npc.position.x - player.x, 2) +
              :math.pow(npc.position.y - player.y, 2)

          out_of_range? = d2 > :math.pow(npc.battle.stop_range + 60, 2)

          stutter =
            if out_of_range? and npc.velocity == {0, 0, 0} do
              stutter + 1
            else
              stutter
            end

          {:cont, {npc, stutter}}
        end
      end)

    assert stutter_ticks == 0,
           "mob stood #{inspect(stutter_ticks)} ticks while clearly out of range"
  end

  test "a rooted mob never moves and strikes only within reach" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 1.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_001_A"},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{sequences: %{Attack_001_A: %{id: 7, time: 1.0}}}
    })

    # zero movement speeds: the mob is rooted (e.g. a Nepenthus plant)
    metadata =
      mob_metadata(
        action: %{walk_speed: 0, run_speed: 0},
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # a far target is not pursued: the mob holds its ground
    state = field_with_player_at(1200, 0)
    {npc, _} = Battle.tick(npc, state, 100)
    assert npc.battle.mode == :chase

    {npc, _} = Battle.tick(npc, state, 200)
    assert npc.position.x == 0
    assert npc.velocity == {0, 0, 0}
    refute npc.battle.cast

    # the player steps into reach: the mob strikes without moving
    state = field_with_player_at(100, 0)
    {npc, _} = Battle.tick(npc, state, 300)
    assert npc.battle.cast

    {npc, hits} = Battle.tick(npc, state, 700)
    assert [%{character_id: 1, attack: 500}] = hits
    assert npc.position.x == 0
    assert npc.velocity == {0, 0, 0}
  end

  test "a mob drops a dead target and walks home" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    npc = mob(map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    state = field_with_player_at(1200, 0)

    # the mob chases well away from its spawn (displaced: >150 units)
    {npc, _} =
      Enum.reduce(1..7, {npc, state}, fn i, {npc, state} ->
        {npc, _hits} = Battle.tick(npc, state, i * 100)
        {npc, state}
      end)

    assert npc.battle.mode == :chase
    assert npc.position.x > 150

    # the player dies: a tombstone stands on the field where they fell
    dead_state = Map.put(state, :tombstones, %{1 => %Types.Tombstone{object_id: 900}})
    {npc, hits} = Battle.tick(npc, dead_state, 800)

    # aggro resets: the mob stops attacking and turns straight back to its
    # spawn point (it is displaced), taking no more swings at the body —
    # the same tick already walks it home
    assert %{mode: :return} = npc.battle
    assert npc.battle.goal == npc.origin
    assert npc.velocity == {-300.0, 0.0, 0.0}
    assert hits == []
    # the first homeward step is the 1ms floor (return_battle seeds the
    # move clock at the drop tick), so barely any ground is lost this tick
    assert_in_delta(npc.position.x, 209.7, 0.5)

    # and it keeps making progress home on the following tick (the first
    # homeward step is the 1ms floor: return_battle seeds the move clock
    # at the drop tick)
    {npc, _} = Battle.tick(npc, dead_state, 900)
    assert_in_delta(npc.position.x, 179.7, 0.5)
  end

  test "a dead player is invisible to the scan" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    npc = mob(map_id: map_id)

    # the player stands well inside sight but is dead (tombstone up)
    state = Map.put(field_with_player_at(100, 0), :tombstones, %{1 => %Types.Tombstone{}})
    {npc, _} = Battle.tick(npc, state, 100)

    assert npc.battle == nil
  end

  test "a mob leashes home when dragged beyond its last-sight from spawn" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    # the player stands where the mob cannot be dragged past its leash
    # (last_sight 2000 from origin) without dropping aggro
    npc = mob(map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    chase_state = field_with_player_at(2300, 0)

    {npc, _} =
      Enum.reduce(1..150, {npc, chase_state}, fn i, {npc, state} ->
        {npc, _hits} = Battle.tick(npc, state, i * 100)
        {npc, state}
      end)

    # the mob turned back before reaching the player
    assert npc.position.x < 2300 - 500

    case npc.battle do
      %{mode: :return} = battle ->
        assert battle.goal == %Types.Coord{x: 0.0, y: 0.0, z: 0.0}

      nil ->
        # already walked all the way home
        assert npc.position.x < 100
    end
  end

  test "a hit from the current target does not tear down the running cast" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{
        sequences: %{Attack_01_A: %{id: 7, time: 2.0}, Attack_Idle_A: %{id: 8}}
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    attacker = %Ms2ex.Schema.Character{id: 1, object_id: 900}

    npc = Battle.aggro(npc, attacker, 0)
    state = field_with_player_at(100, 0)

    # the swing starts (a 2s cast)
    {npc, _} = Battle.tick(npc, state, 100)
    assert npc.battle.cast

    # the player keeps attacking mid-swing: the cast must survive and the
    # chase state (stop range, path) must stay intact
    npc = Battle.aggro(npc, attacker, 600)
    assert npc.battle.cast, "a repeated hit must not cancel the running cast"

    {npc, hits} = Battle.tick(npc, state, 1_100)
    assert [%{character_id: 1}] = hits

    # a different attacker takes over the battle
    other = %Ms2ex.Schema.Character{id: 2, object_id: 901}
    npc = Battle.aggro(npc, other, 1_200)
    assert npc.battle.target_id == 2
  end

  test "a mob gives up on an unreachable target and walks home" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @islands
    })

    on_exit(fn -> :persistent_term.erase({:navmesh_native, xblock}) end)

    # the mob's home is the main island but it stands near its edge; the
    # player is on the detached island, inside last-sight but unreachable
    npc =
      mob(
        map_id: map_id,
        position: %Types.Coord{x: 3900, y: 0, z: 0},
        # dragged away from home before the fight
        origin: %Types.Coord{x: 0, y: 0, z: 0}
      )

    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    unreachable = field_with_player_at(6200, 0)

    # still trying during the grace period
    {npc, _} = Battle.tick(npc, unreachable, 500)
    assert npc.battle

    # grace period over: gives up and walks home
    {npc, _} =
      Enum.reduce(6..400, {npc, nil}, fn i, {npc, _} ->
        {npc, _hits} = Battle.tick(npc, unreachable, i * 100)
        {npc, nil}
      end)

    assert npc.battle == nil, "mob should have given up and arrived home"
    assert npc.position.x < 400
  end

  test "a mob leashes while following a partial route to another mesh island" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open
    })

    on_exit(fn -> :persistent_term.erase({:navmesh_native, xblock}) end)

    npc =
      mob(
        map_id: map_id,
        position: %Types.Coord{x: 500, y: 0, z: 0},
        origin: %Types.Coord{x: 0, y: 0, z: 0}
      )

    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # the player stands on a stacked floor above: every search returns a
    # truncated corridor that ends before the target
    Mimic.stub(Ms2ex.Navigation, :find_path, fn _map_id, _from, _to ->
      {:partial, [%Types.Coord{x: 900, y: 0, z: 0}]}
    end)

    unreachable = field_with_player_at(900, 400)

    # during the grace period the mob pursues the partial route
    {npc, _} = Battle.tick(npc, unreachable, 500)
    assert npc.battle

    # grace over: the leash fires even though every search yielded a route
    {npc, _} = Battle.tick(npc, unreachable, 4_500)

    assert npc.battle == nil or npc.battle.mode == :return,
           "mob must leash off a partial route, not chase forever"
  end

  test "a mob that stood through a cast resumes the chase at per-tick speed" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    # stub_metadata replaces the whole storage stub, so the navmesh keys
    # are re-declared here alongside the skill/animation docs
    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 1.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_001_A"},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      # anikey docs key on the lowercased model name; declaring the keys
      # here also makes the atoms exist for Storage.Animations' to_existing_atom
      "animation:testmob" => %{
        sequences: %{
          Attack_001_A: %{id: 7, time: 1.0},
          Attack_Idle_A: 8,
          Run_A: 9,
          Idle_A: 10
        }
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)

    # engage and complete one full cast cycle (windup, resolve, cooldown)
    state = field_with_player_at(100, 0)
    {npc, _} = Battle.tick(npc, state, 100)
    {npc, _} = Battle.tick(npc, state, 200)
    assert npc.battle.cast

    # the swing pins its sequence in one control and holds it through the
    # playback (no re-facing churn mid-swing)
    {npc, _} = Battle.tick(npc, state, 300)
    assert npc.animation == 7

    {npc, _} = Battle.tick(npc, state, 700)
    assert npc.battle.cast == nil

    {npc, _} = Battle.tick(npc, state, 750)
    assert npc.animation == 7

    # between swings the mob settles into its combat idle
    {npc, _} = Battle.tick(npc, state, 1_250)
    assert npc.animation == 8

    # the player breaks away: the first chase tick advances exactly the run
    # speed × real elapsed time (50ms since the last stand at 1_250), not a
    # clamped multi-tick lurch
    state = field_with_player_at(1400, 0)
    {npc, _} = Battle.tick(npc, state, 1_300)
    assert npc.velocity != {0, 0, 0}
    assert_in_delta(npc.position.x, 15.0, 0.5)
  end

  test "the swing plays for the attack sequence's playback length" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_001_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{
        # the swing plays for 2.0s; the hit lands 40% in
        sequences: %{Attack_001_A: %{id: 7, time: 2.0}, Attack_Idle_A: %{id: 8}}
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)

    state = field_with_player_at(100, 0)
    {npc, _} = Battle.tick(npc, state, 100)
    {npc, _} = Battle.tick(npc, state, 200)
    assert %{hit_at: 1_000, end_at: 2_200} = npc.battle.cast

    # before the hit point the swing is still winding up
    {npc, hits} = Battle.tick(npc, state, 900)
    assert npc.battle.cast
    assert hits == []

    # the hit lands at the 40% mark of the 2s swing
    {npc, [hit]} = Battle.tick(npc, state, 1_050)
    assert %{character_id: 1, attack: 500} = hit
    assert npc.battle.cast == nil

    # through the swing's tail the mob stays occupied (the cooldown floor
    # from the resolve ran out at 1_800, but the animation gates until 2_200)
    {npc, _} = Battle.tick(npc, state, 2_100)
    assert npc.battle.cast == nil
    assert npc.animation == 7
    refute npc.battle.cast

    # and the next swing only starts once the previous one ended
    {npc, _} = Battle.tick(npc, state, 2_250)
    assert npc.battle.cast
    assert npc.battle.cast.hit_at == 3_050
  end

  test "a projectile hit resolves at the release keyframe and carries its splash cube" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    point: "Atk01",
                    magic_path_id: 5065,
                    damage: %{count: 1, rate: 2.0, value: 0},
                    skills: [
                      # the bomb's explosion cube: fires where the shot lands
                      %{
                        id: 40_214_002,
                        level: 1,
                        has_splash: true,
                        splash: %{delay: 1500}
                      },
                      # a condition effect referencing the skill itself:
                      # never detonates a cube
                      %{
                        id: 40_300_011,
                        level: 1,
                        has_splash: false,
                        splash: %{delay: 0}
                      }
                    ]
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{
        sequences: %{Attack_01_A: %{id: 7, time: 1.0, keys: %{Atk01: 0.5}}}
      },
      # velocity 300 units/s: the 300-unit flight to the player takes 10ms
      "table:magicpath.xml" => %{
        table: %{entries: %{"5065" => [%{velocity: 30_000.0, distance: 600.0, look_at_type: 0}]}}
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    state = field_with_player_at(250, 0)
    {npc, _} = Battle.tick(npc, state, 100)
    {npc, _} = Battle.tick(npc, state, 200)

    # the release keyframe resolves the hit; the damage applies in the
    # same breath (the seed render is the client's, bound to the launch
    # record's uid chain)
    {_npc, hits} = Battle.tick(npc, state, 750)

    # the hit carries only its splash effect skills (the explosion cube),
    # not condition effects, each with its splash delay
    assert [
             %{
               character_id: 1,
               magic_path_id: 5065,
               hit_skills: [%{skill_id: 40_214_002, level: 1, delay_ms: 1500}]
             }
           ] = hits
  end

  test "a multi-motion swing fires the projectile motion's magic path" do
    {map_id, _xblock} = unique_map()

    # a windup motion followed by the firing motion that carries the
    # projectile (the shape of the broccoli-shooter's skill)
    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_B", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 1200.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 0, rate: 0.0, value: 0}
                  }
                ]
              },
              %{
                motion_property: %{sequence_name: "Attack_02_B", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 2400.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    magic_path_id: 5065,
                    damage: %{count: 1, rate: 1.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{
        sequences: %{
          Attack_01_B: %{id: 21, time: 0.5},
          Attack_02_B: %{id: 22, time: 1.0},
          Attack_Idle_A: %{id: 8}
        }
      },
      "table:magicpath.xml" => %{
        table: %{entries: %{"5065" => [%{velocity: 30_000.0, distance: 600.0, look_at_type: 1}]}}
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)

    # the player stands beyond the windup attack's 1200 reach but inside
    # the firing attack's 2400: the range re-check must use the firing
    # attack's reach or the swing would whiff
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    topic = "battle-motion-announce-test"
    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)
    state = field_with_player_at(1300, 0) |> Map.put(:topic, topic)

    {npc, _} = Battle.tick(npc, state, 100)

    # the cast spans both motions (1.5s) and the hit lands inside the
    # firing motion: 500ms windup + 40% of the 1s firing motion
    assert %{hit_at: 1_000, end_at: 1_600, magic_path_id: 5065} = npc.battle.cast

    # the cast pins the first motion's sequence in a single control; no
    # further CONTROL touches it while the swing plays
    assert npc.animation == 21

    # the cast's skill-use record announced the swing
    assert_receive {:push, <<0x3D::little-16, _::binary>>}, 200

    # past the windup's playback the firing motion is announced through
    # the skill channel (same cast, motion 1) — the control stays silent
    {npc, _} = Battle.tick(npc, state, 750)
    assert_receive {:push, <<0x3D::little-16, _::binary>>}, 200
    assert npc.animation == 21

    {_npc, hits} = Battle.tick(npc, state, 1_050)

    # the release record's tick anchors at the cast's start, not the
    # resolve: the windup's span is the client clock's margin
    assert [%{magic_path_id: 5065, server_tick: 100, motion_point: 1}] = hits
  end

  test "a swing lands with its striking motion, not the damageless windup" do
    {map_id, _xblock} = unique_map()

    # a windup motion whose attack deals no damage, then the striking
    # motion (the shape of the giant madron's fist slam)
    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 400.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 0, rate: 1.0, value: 0}
                  }
                ]
              },
              %{
                motion_property: %{sequence_name: "Attack_02_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 350.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 1.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{
        sequences: %{
          Attack_01_A: %{id: 21, time: 0.5},
          Attack_02_A: %{id: 22, time: 1.0},
          Attack_Idle_A: %{id: 8}
        }
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    topic = "battle-windup-strike-test"
    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)
    state = field_with_player_at(300, 0) |> Map.put(:topic, topic)

    {npc, _} = Battle.tick(npc, state, 100)

    # the hit waits for the striking motion: 500ms windup + 40% of it
    assert %{hit_at: 1_000, end_at: 1_600} = npc.battle.cast
    assert_receive {:push, <<0x3D::little-16, start_uid::little-64, _::binary>>}, 200

    # nothing lands during the windup
    {npc, []} = Battle.tick(npc, state, 500)

    # the striking motion is announced once, before its hit lands — a
    # repeated record would restart the strike on the client
    {npc, []} = Battle.tick(npc, state, 750)
    assert_receive {:push, <<0x3D::little-16, strike_uid::little-64, _::binary>>}, 200
    {npc, []} = Battle.tick(npc, state, 850)
    {npc, []} = Battle.tick(npc, state, 950)
    refute_receive {:push, <<0x3D::little-16, _::binary>>}, 50

    {npc, hits} = Battle.tick(npc, state, 1_050)
    assert [%{motion_point: 1, range: 350.0}] = hits

    # the next swing starts under a record id no earlier record used: the
    # client drops a skill-use whose id it has already seen
    {_npc, _} =
      Enum.reduce([1_700, 2_200, 2_700, 3_200], {npc, []}, fn now, {npc, _} ->
        Battle.tick(npc, state, now)
      end)

    assert_receive {:push, <<0x3D::little-16, next_uid::little-64, _::binary>>}, 200
    assert next_uid not in [start_uid, strike_uid]
  end

  test "the hit lands at the firing attack's animation keyframe" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    point: "Atk01",
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      # the release keyframe sits 80% into the 1s swing
      "animation:testmob" => %{
        sequences: %{
          Attack_01_A: %{id: 7, time: 1.0, keys: %{Atk01: 0.8}},
          Attack_Idle_A: %{id: 8}
        }
      }
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)

    state = field_with_player_at(100, 0)
    {npc, _} = Battle.tick(npc, state, 100)
    {npc, _} = Battle.tick(npc, state, 200)

    # the swing releases at the keyframe, not at the 40% guess
    assert %{hit_at: 1_000, end_at: 1_200} = npc.battle.cast

    {_npc, hits} = Battle.tick(npc, state, 1_050)
    assert [%{character_id: 1}] = hits
  end

  test "a mob in stop range swings at its target on cooldown" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    # skill metadata: a single swing with a 300-unit range and a 1s cooldown
    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 1.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_001_A"},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{sequences: %{Attack_001_A: %{id: 7, time: 1.0}}}
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)

    # player stands within the 130-unit stop range
    state = field_with_player_at(100, 0)
    {npc, _} = Battle.tick(npc, state, 100)

    assert %{mode: :chase} = battle = npc.battle
    refute battle.cast, "the tick that engages does not swing yet"

    # the next tick starts the swing
    {npc, _} = Battle.tick(npc, state, 200)
    assert %{skill_id: 4001, hit_done?: false} = npc.battle.cast

    # past the windup: the swing resolves — the hit is queued, the
    # cast is cleared and the cooldown gates the next swing
    {npc, [hit]} = Battle.tick(npc, state, 700)
    assert %{character_id: 1, attack: 500, rate: 2.0, skill_id: 4001} = hit
    assert npc.battle.cast == nil
    assert npc.battle.next_attack_at >= 700

    # past the cast end: cooldown gates the next swing
    {npc, _} = Battle.tick(npc, state, 1_300)
    assert npc.battle.cast == nil
    assert npc.battle.next_attack_at >= 1_300

    refute elem(Battle.tick(npc, state, 1_350), 0).battle.cast
    assert elem(Battle.tick(npc, state, 2_400), 0).battle.cast
  end

  test "the swing whiffs when the target leaves range before the hit lands" do
    {map_id, xblock} = unique_map()

    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open,
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_001_A"},
                attacks: [
                  %{
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 300.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    damage: %{count: 1, rate: 2.0, value: 0}
                  }
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => %{sequences: %{Attack_001_A: %{id: 7, time: 1.0}}}
    })

    metadata = mob_metadata(skill: [%{id: 4001, level: 1}])
    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    {npc, _} = Battle.tick(npc, field_with_player_at(100, 0), 100)

    # the player teleports far away before the windup completes
    far_state = field_with_player_at(3_000, 0)
    {_npc, hits} = Battle.tick(npc, far_state, 700)

    assert hits == []
  end

  test "no navmesh on the map: the mob engages but holds position" do
    npc = mob()
    state = field_with_player_at(300, 0)

    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    x_before = npc.position.x
    {npc, _} = Battle.tick(npc, state, 1_000)

    assert npc.battle
    assert npc.battle.path == nil
    assert npc.velocity == {0, 0, 0}
    assert npc.position.x == x_before
  end

  test "a displaced mob walks home and heals after losing its target" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    npc = mob(map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # chase the player far from home
    chase_state = field_with_player_at(1500, 0)

    {npc, _} =
      Enum.reduce(1..60, {npc, chase_state}, fn i, {npc, state} ->
        {npc, _hits} = Battle.tick(npc, state, i * 100)
        {npc, state}
      end)

    assert npc.position.x > 800, "mob should have left its spawn area"

    # wound it and tag it before the target vanishes
    npc =
      npc
      |> Map.put(:stats, put_in(npc.stats, [:health, :current], 500))
      |> Map.put(:damage_dealers, %{1 => :deal})
      |> Map.put(:first_attacker, 1)
      |> Map.put(:last_attacker, 1)

    # the player leaves the field: the mob switches to walking home
    {npc, _} = Battle.tick(npc, %{players: %{}, player_positions: %{}}, 61 * 100)
    assert %{mode: :return} = npc.battle
    assert npc.battle.goal == %Types.Coord{x: 0.0, y: 0.0, z: 0.0}

    # and it arrives home, healed, tags cleared
    {npc, _} =
      Enum.reduce(62..400, {npc, nil}, fn i, {npc, _} ->
        {npc, _hits} = Battle.tick(npc, %{players: %{}, player_positions: %{}}, i * 100)
        {npc, nil}
      end)

    assert npc.battle == nil, "mob should go idle once home"
    assert npc.position.x <= 60 + 10
    assert npc.stats.health.current == npc.stats.health.total
    assert npc.damage_dealers == %{}
    assert npc.first_attacker == nil
    assert npc.last_attacker == nil
  end

  test "an undisplaced mob goes straight idle on disengage" do
    npc = mob()
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # the target disappears while the mob never left home
    {npc, _} = Battle.tick(npc, %{players: %{}, player_positions: %{}}, 6_000)

    assert npc.battle == nil
  end

  test "a returning mob re-aggros when the player attacks it" do
    {map_id, xblock} = unique_map()
    stub_navmesh(xblock, map_id)

    npc = mob(map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    chase_state = field_with_player_at(1500, 0)

    {npc, _} =
      Enum.reduce(1..60, {npc, chase_state}, fn i, {npc, state} ->
        {npc, _hits} = Battle.tick(npc, state, i * 100)
        {npc, state}
      end)

    # target vanishes -> starts walking home
    {npc, _} = Battle.tick(npc, %{players: %{}, player_positions: %{}}, 61 * 100)
    assert %{mode: :return} = npc.battle

    # the player attacks it mid-route: back on the chase
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 62 * 100)
    {npc, _} = Battle.tick(npc, chase_state, 62 * 100 + 50)

    assert %{mode: :chase} = npc.battle
    assert npc.battle.target_id == 1
  end

  # -- helpers ------------------------------------------------------------------

  defp aggroed_mob do
    npc = mob()
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)
    %{npc | battle: %{npc.battle | stop_range: 120.0}}
  end

  defp unique_map do
    suffix = System.unique_integer([:positive])
    {991_000_000 + suffix, "test_chase_#{suffix}"}
  end

  # a flat 40x40 navmesh quad (navmesh meters) for chase movement
  defp stub_navmesh(xblock, map_id) do
    stub_metadata(%{
      "map:#{map_id}" => %{x_block: xblock},
      "navmesh_bin:#{xblock}" => @open
    })

    on_exit(fn -> :persistent_term.erase({:navmesh_native, xblock}) end)
    :ok
  end
end
