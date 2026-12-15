defmodule Ms2ex.FriendlyAttackTest do
  use Ms2ex.DataCase, async: true
  use Mimic

  alias Ms2ex.Collision
  alias Ms2ex.GameHandlers
  alias Ms2ex.Managers
  alias Ms2ex.Schema
  alias Ms2ex.Types

  # the Heavy Gunner's Reload: four attack points that reach the caster
  # (friendly, caster first) and restore 50 spirit each through a 100ms
  # recovery effect
  @reload_id 10_600_071
  @caster_object_id 10_000_001
  @cast_id 0x0000_4871_284C_87FB

  setup do
    stub_metadata(%{"additional-effect:#{@reload_id}_1" => reload_effect()})
    :ok
  end

  describe "target report of a friendly attack" do
    test "applies the attack's effects to the caster instead of looking for mobs" do
      caster = character(1, @caster_object_id)
      test_pid = self()

      stub(Managers.Character, :call, fn 1, :lookup -> {:ok, caster} end)

      stub(Managers.Field, :friendly_targets, fn _caster, _prism, _reported, limit ->
        send(test_pid, {:friendly_limit, limit})
        []
      end)

      stub(Managers.Field, :apply_attack_effects, fn owner, skill_cast ->
        send(test_pid, {:applied, owner.id, skill_cast.attack_point})
        :ok
      end)

      stub(Managers.Field, :targets_in_prism, fn _caster, _prism, _limit ->
        flunk("a friendly attack must not resolve hostile targets")
      end)

      {:ok, _} =
        Managers.SkillCast.start_link(%Types.SkillCast{
          id: @cast_id,
          skill_id: @reload_id,
          skill_level: 1,
          meta: reload_meta(),
          caster: caster,
          rotation: %Types.Coord{x: 0, y: 0, z: 0}
        })

      # the client's report for the second attack point: one target, the
      # caster's own object id
      GameHandlers.Skill.handle(
        Base.decode16!(
          "0101FB874C28714800001F04000081969800C82C26455120A3C500903B45C82C26455120A3C500903B4500000000000000000000AC4201010000000081969800" <>
            "00"
        ),
        nil
      )

      # the caster takes the report's single slot, so no ally is looked up
      assert_received {:applied, 1, 1}
      refute_received {:friendly_limit, _limit}
      refute_received {:applied, _other, _attack_point}
    end
  end

  describe "friendly_targets" do
    test "picks living allies inside the volume, never the caster" do
      prism =
        Collision.build_prism(
          hd(attacks()).range,
          %Types.Coord{x: 0, y: 0, z: 0},
          0
        )

      state = %{
        players: %{1 => 101, 2 => 102, 3 => 103, 4 => 104},
        tombstones: %{3 => %{}},
        player_positions: %{
          1 => %{position: %Types.Coord{x: 0, y: 0, z: 0}},
          2 => %{position: %Types.Coord{x: 50, y: 0, z: 0}},
          3 => %{position: %Types.Coord{x: 0, y: 50, z: 0}},
          4 => %{position: %Types.Coord{x: 900, y: 0, z: 0}}
        }
      }

      assert {:reply, [2], ^state} =
               Managers.Field.handle_call({:friendly_targets, 1, prism, [], 5}, self(), state)

      assert {:reply, [], ^state} =
               Managers.Field.handle_call({:friendly_targets, 1, prism, [], 0}, self(), state)
    end

    test "falls back to the reported players when the attack has no volume" do
      state = %{
        players: %{1 => 101, 2 => 102, 4 => 104},
        tombstones: %{},
        player_positions: %{}
      }

      assert {:reply, [2], ^state} =
               Managers.Field.handle_call(
                 {:friendly_targets, 1, nil, [101, 102, 999], 5},
                 self(),
                 state
               )
    end
  end

  describe "apply_attack_effects" do
    test "Reload's effect restores 50 spirit to its owner on its proc" do
      caster = character(1, @caster_object_id)
      test_pid = self()

      stub(Managers.Character, :call, fn 1, {:compute_buff_status, _status} -> %{} end)

      stub(Managers.Character, :cast, fn %Schema.Character{id: id}, message ->
        send(test_pid, {:character_cast, id, message})
        :ok
      end)

      state = %{
        topic: "friendly-attack-topic",
        buffs: %{},
        local_id_counter: 61_000_000
      }

      skill_cast = %Types.SkillCast{
        id: @cast_id,
        skill_id: @reload_id,
        skill_level: 1,
        meta: reload_meta(),
        caster: caster,
        attack_point: 1
      }

      {:reply, :ok, state} =
        Managers.Field.handle_call({:apply_attack_effects, skill_cast, caster}, self(), state)

      assert [{{@caster_object_id, @reload_id, @caster_object_id}, buff_id}] =
               Map.to_list(state.buffs)

      assert_receive {:buff_tick, ^buff_id}, 1_000
      Managers.Field.Buff.tick(buff_id, state)

      assert_received {:character_cast, 1, {:increase_stats, [spirit: 50]}}
    end
  end

  defp character(id, object_id) do
    %Schema.Character{
      id: id,
      name: "Gunner",
      object_id: object_id,
      map_id: 2_000_117,
      channel_id: 1,
      stats: %{
        critical_rate_cur: 0,
        health_max: 290,
        health_cur: 290,
        spirit_max: 100,
        spirit_cur: 0,
        stamina_max: 120,
        stamina_cur: 120,
        magical_atk_cur: 3
      },
      sender_session_pid: nil,
      field_pid: nil,
      party_id: nil
    }
  end

  defp reload_meta do
    %{
      id: @reload_id,
      state: %{state: 0, recharge_max_count: 0, cooldown_group_id: 0, in_battle: true},
      property: %{type: 0, max_level: 1, attack_type: 0},
      levels: %{
        "1" => %{
          consume: %{stat: %{}, meso: 0, hp_rate: 0.0, use_item: false},
          skills: [],
          condition: [],
          cooldown_time: 0.0,
          motions: [
            %{
              attacks: attacks(),
              motion_property: %{
                sequence_name: "HeavyGunner_Reload_A",
                sequence_speed: 1.0,
                move_distance: 0.0,
                face_target: true
              }
            }
          ]
        }
      }
    }
  end

  defp attacks do
    for point <- ["p0", "p1", "p2", "p3"] do
      %{
        point: point,
        range: %{
          type: 2,
          width: 0.0,
          height: 150.0,
          range_offset_x: 0.0,
          range_offset_y: 0.0,
          range_offset_z: 0.0,
          rotate_z_degree: 0.0,
          end_width: 0.0,
          distance: 150.0,
          range_add_z: 0.0,
          range_add_y: 0.0,
          range_add_x: 0.0,
          include_caster: 1,
          apply_target: 2
        },
        arrow: %{overlap: false},
        damage: %{
          count: 0,
          value: 0,
          rate: 0.0,
          damage_by_target_max_hp: 0.0,
          is_const_damage: false
        },
        skills: [],
        skills_on_damage: [
          %{
            id: @reload_id,
            level: 1,
            overlap_count: 1,
            has_splash: false,
            splash: %{
              interval: 0,
              delay: 0,
              fire_count: 1,
              remove_delay: 0,
              use_direction: true,
              immediate_active: false
            }
          }
        ],
        magic_path_id: 0,
        cube_magic_path_id: 0
      }
    end
  end

  defp reload_effect do
    %{
      id: @reload_id,
      level: 1,
      status: %{values: %{}, rates: %{}, special_values: %{}, special_rates: %{}},
      update: %{cancel: nil, reset_cooldown: []},
      dot: %{damage: nil, buff: nil},
      property: %{
        type: 1,
        category: 0,
        remove_on_logout: false,
        event_type: :none,
        duration_tick: 100,
        stun: 0,
        interval_tick: 100,
        delay_tick: 0,
        max_count: 1,
        keep_condition: :timer_duration,
        keep_on_death: false
      },
      skills: [],
      shield: nil,
      tick_skills: [],
      modify_overlap: [],
      reset_condition: 0,
      recovery: %{
        sp_value: 50,
        ep_value: 0,
        hp_value: 0,
        disable_crit: true,
        hp_rate: 0.0,
        recovery_rate: 0.0,
        sp_rate: 0.0,
        ep_rate: 0.0
      },
      persist_end_tick: 1
    }
  end
end
