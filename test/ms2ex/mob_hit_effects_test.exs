defmodule Ms2ex.MobHitEffectsTest do
  # these tests drive global Mimic stubs (sync_ticks, Character.call) and a
  # shared fixture object id, so they must not run concurrently: parallel
  # tests stomp each other's stub values and tick each other's mobs
  use Ms2ex.DataCase, async: false

  alias Ms2ex.Managers
  alias Ms2ex.Managers.Field.Npc
  alias Ms2ex.Managers.Field.Npc.Battle
  alias Ms2ex.Types

  test "a swing resolves every player inside its volume" do
    {map_id, _xblock} = unique_map()

    # the chimera's slam: one wide cylinder whose every hit point carries
    # a stun for whoever it lands on
    stub_metadata(%{
      "skill:4001" => chimera_skill(target_count: 50, skills: [stun_entry()]),
      "animation:testmob" => testmob_animation()
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # a cylinder reaches in every direction: all three players stand inside it
    state =
      field_with_players_at([{300, 0}, {600, 0}, {-300, 0}])
      |> Map.put(:topic, "wide-volume-test")

    {npc, []} = Battle.tick(npc, state, 100)
    {_npc, hits} = Battle.tick(npc, state, 400)

    assert [%{character_id: 1}, %{character_id: 2}, %{character_id: 3}] = hits

    Enum.each(hits, fn hit ->
      assert [%{id: 50_000_013, level: 1, overlap_count: 1, condition: condition}] =
               hit.hit_effects

      assert condition[:skill_target] == 2
      assert hit.hit_effects_on_damage == []
    end)
  end

  test "the target count caps the swing's victims" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => chimera_skill(target_count: 1, skills: []),
      "animation:testmob" => testmob_animation()
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    state = field_with_players_at([{300, 0}, {600, 0}]) |> Map.put(:topic, "target-cap-test")

    {npc, []} = Battle.tick(npc, state, 100)
    {_npc, hits} = Battle.tick(npc, state, 400)

    # resolved in field order: the first player takes the single seat
    assert [%{character_id: 1}] = hits
  end

  test "a box volume only reaches along the mob's facing" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  wide_slam_attack(
                    target_count: 50,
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
                    skills: []
                  )
                ]
              }
            ]
          }
        }
      },
      "animation:testmob" => testmob_animation()
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    # the mob faces the aggro target: one player in front of the box, one
    # behind the mob, one off to the side past the width
    state =
      field_with_players_at([{150, 0}, {-150, 0}, {0, 300}])
      |> Map.put(:topic, "box-facing-test")

    {npc, []} = Battle.tick(npc, state, 100)
    {_npc, hits} = Battle.tick(npc, state, 400)

    assert [%{character_id: 1}] = hits
  end

  test "a wide swing stuns every player it lands on" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  wide_slam_attack(
                    target_count: 50,
                    skills: [stun_entry()],
                    skills_on_damage: [
                      %{
                        id: 50_000_100,
                        level: 1,
                        has_splash: false,
                        overlap_count: 1,
                        condition: wide_condition()
                      }
                    ]
                  )
                ]
              }
            ]
          }
        }
      },
      "additional-effect:50000013_1" => stun_effect(),
      "additional-effect:50000100_1" => tracked_effect(),
      "animation:testmob" => testmob_animation()
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    topic = "wide-stun-test"

    state =
      field_with_players_at([{300, 0}, {600, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      1, {:mob_hit, _hit} -> {:ok, %{dmg: 500}}
      2, {:mob_hit, _hit} -> {:ok, %{dmg: 500}}
      1, :lookup -> {:ok, %Ms2ex.Schema.Character{id: 1, object_id: 900}}
      2, :lookup -> {:ok, %Ms2ex.Schema.Character{id: 2, object_id: 901}}
      _id, {:compute_buff_status, _status} -> %{}
      id, msg -> raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    # the cast starts on this tick (skill-use goes out) and resolves on the
    # next: both players take the hit and both effects attach
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)

    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})

    # both players carry both effects: the stun for 2s and the tracked one
    buff_keys = Map.keys(state.buffs)

    stun_keys =
      Enum.filter(buff_keys, fn {_owner, skill_id, _caster} -> skill_id == 50_000_013 end)

    tracked_keys =
      Enum.filter(buff_keys, fn {_owner, skill_id, _caster} -> skill_id == 50_000_100 end)

    assert Map.new(stun_keys, fn {owner, _skill_id, _caster} -> {owner, true} end) == %{
             900 => true,
             901 => true
           }

    assert Map.new(tracked_keys, fn {owner, _skill_id, _caster} -> {owner, true} end) == %{
             900 => true,
             901 => true
           }

    stun = state.buffs |> Map.get(hd(stun_keys)) |> Managers.Buff.fetch()
    assert stun.effect.property.stun == 1
    assert stun.end_tick - stun.start_tick == 2_000
    assert stun.stacks == 1

    assert_receive {:push,
                    <<0x48::little-16, 0::8, 900::little-32, _::little-32, 50_000_001::little-32,
                      _::binary>>},
                   200

    assert_receive {:push,
                    <<0x48::little-16, 0::8, 901::little-32, _::little-32, 50_000_001::little-32,
                      _::binary>>},
                   200
  end

  test "a dodged swing whiffs silently: no seed, no damage" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [
                  wide_slam_attack(
                    target_count: 50,
                    range: %{
                      type: 1,
                      distance: 300.0,
                      width: 200.0,
                      end_width: 200.0,
                      height: 650.0,
                      rotate_z_degree: 0,
                      range_offset_x: 0,
                      range_offset_y: 0,
                      range_offset_z: 0
                    },
                    magic_path_id: 95_008,
                    skills: [stun_entry()]
                  )
                ]
              }
            ]
          }
        }
      },
      "additional-effect:50000013_1" => stun_effect(),
      "animation:testmob" => testmob_animation(),
      "table:magicpath.xml" => %{
        table: %{
          entries: %{
            "95008" => [%{velocity: 500.0, distance: 300.0, look_at_type: 1}]
          }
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

    # the mob faces the target at cast start, so the player begins inside
    # the volume — then escapes the swing's reach during the windup
    topic = "whiff-launch-test"

    state =
      field_with_players_at([{150, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      id, msg -> raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)

    # the player escapes the swing's reach during the windup: the volume
    # follows the caster's turn toward its target, so only leaving the
    # lane's distance breaks the swing — it whiffs with no victims to hit
    dodged =
      put_in(
        state,
        [:player_positions, 1, :position],
        %Types.Coord{x: 0, y: 500, z: 0.0}
      )

    state = Npc.tick(%{dodged | npcs: %{npc.object_id => npc}})

    # the launch record went out unanchored (target 0): the client renders
    # the seed flying along the cast's aim past the dodger, no damage
    assert_receive {:push, <<0x3E::little-16, _::binary>> = launch_bytes}, 200

    import Ms2ex.Packets.PacketReader

    {_opcode, launch_bytes} = get_short(launch_bytes)
    {mode, launch_bytes} = get_byte(launch_bytes)
    {cast_uid, launch_bytes} = get_long(launch_bytes)
    {_caster_id, launch_bytes} = get_int(launch_bytes)
    {skill_id, launch_bytes} = get_int(launch_bytes)
    {_skill_level, launch_bytes} = get_short(launch_bytes)
    {_motion_point, launch_bytes} = get_byte(launch_bytes)
    {_attack_point, launch_bytes} = get_byte(launch_bytes)
    {_position, launch_bytes} = get_short_coord(launch_bytes)
    {_direction, launch_bytes} = get_coord(launch_bytes)
    {_animate, launch_bytes} = get_bool(launch_bytes)
    {_server_tick, launch_bytes} = get_int(launch_bytes)
    {target_count, launch_bytes} = get_byte(launch_bytes)
    {_prev_uid, launch_bytes} = get_long(launch_bytes)
    {_uid, launch_bytes} = get_long(launch_bytes)
    {target_id, _launch_bytes} = get_int(launch_bytes)

    assert mode == 0
    assert cast_uid != 0
    assert skill_id == 4001
    assert target_count == 1
    assert target_id == 0

    # no damage packet, no buffs: nothing hit anyone
    refute_receive {:push, <<0x3E::little-16, 1::8, _::binary>>}, 50
    assert state.buffs == %{}
    assert Map.get(state, :projectiles, %{}) == %{}
  end

  test "a released seed flies its line and lands when the flight reaches the victim" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [seed_attack()]
              }
            ]
          }
        }
      },
      "animation:testmob" => testmob_animation(),
      "table:magicpath.xml" => %{
        table: %{
          entries: %{
            "95008" => [%{velocity: 500.0, distance: 300.0, look_at_type: 1}]
          }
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

    topic = "seed-flight-test"

    state =
      field_with_players_at([{150, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      1, {:mob_hit, _hit} ->
        send(self(), :seed_landed)
        {:ok, %{dmg: 500}}

      1, :lookup ->
        {:ok, %Ms2ex.Schema.Character{id: 1, object_id: 900}}

      _id, {:compute_buff_status, _status} ->
        %{}

      id, msg ->
        raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    # the launch record carries the shot's direction and no target: the
    # client flies the seed straight along it
    assert_receive {:push, <<0x3E::little-16, _::binary>> = launch_bytes}, 200

    import Ms2ex.Packets.PacketReader

    {_opcode, launch_bytes} = get_short(launch_bytes)
    {_mode, launch_bytes} = get_byte(launch_bytes)
    {cast_uid, launch_bytes} = get_long(launch_bytes)
    {_caster_id, launch_bytes} = get_int(launch_bytes)
    {_skill_id, launch_bytes} = get_int(launch_bytes)
    {_skill_level, launch_bytes} = get_short(launch_bytes)
    {_motion_point, launch_bytes} = get_byte(launch_bytes)
    {_attack_point, launch_bytes} = get_byte(launch_bytes)
    {_position, launch_bytes} = get_short_coord(launch_bytes)
    {_direction, launch_bytes} = get_coord(launch_bytes)
    {_animate, launch_bytes} = get_bool(launch_bytes)
    {_server_tick, launch_bytes} = get_int(launch_bytes)
    {target_count, launch_bytes} = get_byte(launch_bytes)
    {_prev_uid, launch_bytes} = get_long(launch_bytes)
    {_uid, launch_bytes} = get_long(launch_bytes)
    {target_id, _launch_bytes} = get_int(launch_bytes)

    assert target_count == 1
    assert target_id == 0
    assert cast_uid != 0

    # the field simulates the same line: the seed reaches the standing
    # victim and the damage lands
    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_600 end)
    state = Npc.tick(state)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_800 end)
    state = Npc.tick(state)

    assert_receive :seed_landed, 200
    assert_receive {:push, <<0x3E::little-16, 1::8, _::binary>> = damage_bytes}, 200

    # the damage record carries the seed's destroy key — the cast's uid and
    # the release record's uid — so the client kills the seed on hit
    {_opcode, damage_bytes} = get_short(damage_bytes)
    {_mode, damage_bytes} = get_byte(damage_bytes)
    {damage_cast_uid, damage_bytes} = get_long(damage_bytes)
    {damage_record_uid, _damage_bytes} = get_long(damage_bytes)

    assert damage_cast_uid != 0
    assert damage_record_uid == 2
    assert Map.get(state, :projectiles, %{}) == %{}
  end

  test "a target that moves through the windup still gets a released seed" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [seed_attack()]
              }
            ]
          }
        }
      },
      "animation:testmob" => testmob_animation(),
      "table:magicpath.xml" => %{
        table: %{
          entries: %{
            "95008" => [%{velocity: 500.0, distance: 300.0, look_at_type: 1}]
          }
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

    topic = "windup-move-test"

    state =
      field_with_players_at([{150, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      1, {:mob_hit, _hit} ->
        send(self(), :seed_landed)
        {:ok, %{dmg: 500}}

      1, :lookup ->
        {:ok, %Ms2ex.Schema.Character{id: 1, object_id: 900}}

      _id, {:compute_buff_status, _status} ->
        %{}

      id, msg ->
        raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    state = Npc.tick(state)

    # the target circles the mob through the windup: same distance, new
    # direction — the swing's volume follows the caster's turn, so the
    # release still resolves them as a victim and the seed flies at the
    # line toward their new position
    moved =
      put_in(
        state,
        [:player_positions, 1, :position],
        %Types.Coord{x: 0, y: 150, z: 0.0}
      )

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)
    state = Npc.tick(moved)

    # a victim-resolved record went out (not a whiff's bare release)
    assert_receive {:push, <<0x3E::little-16, _::binary>> = launch_bytes}, 200

    import Ms2ex.Packets.PacketReader

    {_opcode, launch_bytes} = get_short(launch_bytes)
    {_mode, launch_bytes} = get_byte(launch_bytes)
    {_cast_uid, launch_bytes} = get_long(launch_bytes)
    {_caster_id, launch_bytes} = get_int(launch_bytes)
    {_skill_id, launch_bytes} = get_int(launch_bytes)
    {_skill_level, launch_bytes} = get_short(launch_bytes)
    {_motion_point, launch_bytes} = get_byte(launch_bytes)
    {_attack_point, launch_bytes} = get_byte(launch_bytes)
    {_position, launch_bytes} = get_short_coord(launch_bytes)
    {_direction, launch_bytes} = get_coord(launch_bytes)
    {_animate, launch_bytes} = get_bool(launch_bytes)
    {_server_tick, launch_bytes} = get_int(launch_bytes)
    {target_count, _launch_bytes} = get_byte(launch_bytes)

    assert target_count == 1
    assert map_size(Map.get(state, :projectiles, %{})) == 1

    # the simulated line reaches the moved victim and the damage lands
    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_600 end)
    state = Npc.tick(state)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_800 end)
    state = Npc.tick(state)

    assert_receive :seed_landed, 200
    assert Map.get(state, :projectiles, %{}) == %{}
  end

  test "a fixed-line seed misses a victim who steps off its line mid-flight" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{
      "skill:4001" => %{
        levels: %{
          "1" => %{
            cooldown_time: 0.0,
            motions: [
              %{
                motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
                attacks: [seed_attack(95_009)]
              }
            ]
          }
        }
      },
      "animation:testmob" => testmob_animation(),
      "table:magicpath.xml" => %{
        table: %{
          entries: %{
            "95009" => [%{velocity: 500.0, distance: 300.0, look_at_type: 0}]
          }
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

    topic = "seed-dodge-test"

    state =
      field_with_players_at([{150, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      id, msg -> raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})

    # the victim steps off the seed's line before it arrives: the flight
    # runs out past them and nothing lands
    dodged =
      put_in(
        state,
        [:player_positions, 1, :position],
        %Types.Coord{x: 150, y: 200, z: 0.0}
      )

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_600 end)
    state = Npc.tick(dodged)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_800 end)
    state = Npc.tick(state)

    # the seed runs out past the dodger and despawns harmlessly
    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000_600 end)
    state = Npc.tick(state)

    refute_receive :seed_landed, 50
    refute_receive {:push, <<0x3E::little-16, 1::8, _::binary>>}, 50
    assert Map.get(state, :projectiles, %{}) == %{}
  end

  test "an overlap shot's impact lands when the field handles its flight message" do
    {map_id, _xblock} = unique_map()

    stub_metadata(%{"animation:testmob" => testmob_animation()})

    npc = mob_with_metadata(mob_metadata(), map_id: map_id)

    topic = "seed-impact-test"

    state =
      field_with_players_at([{150, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      1, {:mob_hit, _hit} ->
        send(self(), :impact_landed)
        {:ok, %{dmg: 500}}

      id, msg ->
        raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    hit = %{
      character_id: 1,
      caster_object_id: npc.object_id,
      target_object_id: 900,
      skill_id: 4001,
      skill_level: 1,
      position: npc.position,
      range: 300.0,
      direction: %Types.Coord{x: 1.0, y: 0.0, z: 0.0},
      attack: 500,
      rate: 1.0,
      magic_path_id: 95_008,
      arrow_overlap: true,
      cast_uid: 12_345,
      motion_point: 0,
      attack_point: 0,
      hit_skills: [],
      hit_effects: [],
      hit_effects_on_damage: [],
      travel_ms: 300,
      flight: 150.0,
      velocity: 500.0,
      server_tick: 1_000_400,
      attack_counter: 1
    }

    # the flight timer elapsed with the victim still on the field: lands
    state = Npc.apply_projectile_impact(state, hit)
    assert_receive :impact_landed, 200

    # the victim left the field mid-flight: the impact is a no-op
    empty = %{state | players: %{}}
    assert Npc.apply_projectile_impact(empty, hit) == empty

    refute_receive :impact_landed, 50
  end

  test "an on-hit entry whose condition wants a missing buff does not attach" do
    {map_id, _xblock} = unique_map()

    # the stun only fires while the victim carries a tracked companion buff
    gated_entry =
      Map.put(stun_entry(), :condition, %{
        skill_target: 2,
        skill_owner: 1,
        owner: %{event_type: 0, has_buff: [], has_not_buff: []},
        caster: %{event_type: 0, has_buff: [], has_not_buff: []},
        target: %{
          event_type: 0,
          has_buff: [%{id: 50_000_100, level: 1, owned: false, count: 0, compare: 0}],
          has_not_buff: []
        }
      })

    stub_metadata(%{
      "skill:4001" => chimera_skill(target_count: 50, skills: [gated_entry]),
      "additional-effect:50000013_1" => stun_effect(),
      "additional-effect:50000100_1" => tracked_effect(),
      "animation:testmob" => testmob_animation()
    })

    metadata =
      mob_metadata(
        skill: [%{id: 4001, level: 1}],
        stat: %{stats: %{health: 1000, physical_atk: 500}}
      )

    npc = mob_with_metadata(metadata, map_id: map_id)
    npc = Battle.aggro(npc, %Ms2ex.Schema.Character{id: 1, object_id: 900}, 0)

    topic = "condition-gate-test"

    state =
      field_with_players_at([{300, 0}])
      |> Map.put(:topic, topic)
      |> Map.put(:npcs, %{npc.object_id => npc})
      |> Map.put(:buffs, %{})
      |> Map.put(:local_id_counter, 0)

    :ok = Phoenix.PubSub.subscribe(Ms2ex.PubSub, topic)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_000 end)

    Mimic.stub(Ms2ex.Managers.Character, :call, fn
      1, {:mob_hit, _hit} -> {:ok, %{dmg: 500}}
      1, :lookup -> {:ok, %Ms2ex.Schema.Character{id: 1, object_id: 900}}
      _id, {:compute_buff_status, _status} -> %{}
      id, msg -> raise("unexpected character call: #{inspect(id)} #{inspect(msg)}")
    end)

    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_000_400 end)
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})

    # the companion buff is missing: no stun attaches
    assert state.buffs == %{}
    refute_receive {:push, <<0x48::little-16, _::binary>>}, 50

    # once the companion buff lands on the victim, the next swing's stun
    # applies: the requirement reads the victim's live buffs
    {_buff, state} =
      Managers.Field.Buff.add_effect_buff_for(
        50_000_100,
        1,
        %{object_id: 50_000_001},
        %{object_id: 900},
        state,
        1
      )

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_001_200 end)
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})
    npc = Map.fetch!(state.npcs, npc.object_id)

    Mimic.stub(Ms2ex, :sync_ticks, fn -> 1_001_500 end)
    state = Npc.tick(%{state | npcs: %{npc.object_id => npc}})

    assert Enum.any?(Map.keys(state.buffs), fn {owner, skill_id, _} ->
             owner == 900 and skill_id == 50_000_013
           end)

    assert_receive {:push, <<0x48::little-16, 0::8, 900::little-32, _::little-32, _::binary>>},
                   200
  end

  # -- helpers ---------------------------------------------------------

  # the chimera's slam shape: one wide cylinder, generous height
  defp chimera_skill(opts) do
    skills = Keyword.get(opts, :skills, [])

    %{
      levels: %{
        "1" => %{
          cooldown_time: 0.0,
          motions: [
            %{
              motion_property: %{sequence_name: "Attack_01_A", sequence_speed: 1.0},
              attacks: [
                wide_slam_attack(
                  target_count: Keyword.get(opts, :target_count, 50),
                  skills: skills
                )
              ]
            }
          ]
        }
      }
    }
  end

  defp unique_map do
    suffix = System.unique_integer([:positive])
    {991_000_000 + suffix, "test_chase_#{suffix}"}
  end

  # a shot's fixture: a lane volume that releases a magic-path projectile
  defp seed_attack(magic_path_id \\ 95_008) do
    wide_slam_attack(
      target_count: 1,
      range: %{
        type: 1,
        distance: 300.0,
        width: 200.0,
        end_width: 200.0,
        height: 650.0,
        rotate_z_degree: 0,
        range_offset_x: 0,
        range_offset_y: 0,
        range_offset_z: 0
      },
      magic_path_id: magic_path_id
    )
  end

  defp wide_slam_attack(opts) do
    defaults = [
      range: %{
        type: 2,
        distance: 2500.0,
        width: 0,
        end_width: 0,
        height: 650.0,
        rotate_z_degree: 0,
        range_offset_x: 0,
        range_offset_y: 0,
        range_offset_z: 0
      },
      damage: %{count: 1, rate: 0.15, value: 0},
      target_count: 50,
      skills: [],
      skills_on_damage: []
    ]

    defaults |> Keyword.merge(opts) |> Map.new()
  end

  # the stun: attached straight to the victims, no companion state
  defp stun_entry do
    %{
      id: 50_000_013,
      level: 1,
      has_splash: false,
      overlap_count: 1,
      condition: wide_condition()
    }
  end

  defp wide_condition do
    %{
      skill_target: 2,
      skill_owner: 1,
      owner: %{event_type: 0, has_buff: [], has_not_buff: []},
      caster: %{event_type: 0, has_buff: [], has_not_buff: []},
      target: %{event_type: 0, has_buff: [], has_not_buff: []}
    }
  end

  # a 2s stun: the client locks the victim for the buff's window
  defp stun_effect do
    %{
      id: 50_000_013,
      property: %{
        type: 2,
        category: 4,
        max_count: 1,
        duration_tick: 2000,
        interval_tick: 0,
        delay_tick: 0,
        stun: 1,
        remove_on_logout: false,
        keep_on_death: false,
        keep_condition: :timer_duration,
        event_type: :none
      },
      status: %{values: %{}, rates: %{}, special_values: %{}, special_rates: %{}},
      dot: %{damage: nil, buff: nil},
      update: %{cancel: nil, reset_cooldown: []}
    }
  end

  # a benign tracked marker effect with no stun
  defp tracked_effect do
    effect = stun_effect()

    %{effect | id: 50_000_100, property: %{effect.property | stun: 0, duration_tick: 5000}}
  end

  defp testmob_animation do
    %{
      sequences: %{
        Attack_01_A: %{id: 21, time: 0.5},
        Attack_Idle_A: %{id: 8}
      }
    }
  end

  defp mob_metadata(overrides \\ []) do
    Map.merge(
      %{
        basic: %{friendly: 0, class: 0, level: 10},
        stat: %{stats: %{health: 1000, movement_speed: 100}},
        model: %{name: "TestMob"},
        capsule: %{radius: 50, height: 150},
        action: %{walk_speed: 100, run_speed: 300},
        distance: %{
          sight: 500,
          sight_height_up: 300,
          sight_height_down: 100,
          last_sight_radius: 2000,
          last_sight_height_up: 400,
          last_sight_height_down: 200
        },
        skill: []
      },
      Map.new(overrides)
    )
  end

  defp mob_with_metadata(metadata, overrides \\ []) do
    overrides
    |> Keyword.put(:npc, Types.Npc.new(%{id: 22_000_000, metadata: metadata}))
    |> mob()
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
      spawn_radius: 0,
      next_target_scan_at: 0
    }

    Types.FieldNpc.new(Map.merge(base, Map.new(overrides)))
  end

  # one player per {x, y} position, ids starting at 1 (object ids 900, 901, ...)
  defp field_with_players_at(positions) do
    placed =
      positions
      |> Enum.with_index(1)
      |> Map.new(fn {{x, y}, character_id} ->
        {character_id, %{position: %Types.Coord{x: x, y: y, z: 0.0}, job_code: nil}}
      end)

    players = Map.new(placed, fn {character_id, _} -> {character_id, 899 + character_id} end)
    %{players: players, player_positions: placed}
  end
end
