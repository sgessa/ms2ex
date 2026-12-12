defmodule Ms2ex.GameHandlers.Skill do
  alias Ms2ex.Collision
  alias Ms2ex.Managers
  alias Ms2ex.Context
  alias Ms2ex.Enums
  alias Ms2ex.Packets
  alias Ms2ex.Types

  import Packets.PacketReader
  import Ms2ex.Net.SenderSession, only: [push: 2]

  @use 0x0
  @attack 0x1
  @sync 0x2
  @tick_sync 0x3
  @cancel 0x4

  @point 0x0
  @target 0x1
  @splash 0x2

  def handle(packet, session) do
    {mode, packet} = get_byte(packet)
    handle_mode(mode, packet, session)
  end

  def handle_mode(@use, packet, session) do
    {cast_id, packet} = get_long(packet)
    {server_tick, packet} = get_int(packet)
    {skill_id, packet} = get_int(packet)
    {skill_level, packet} = get_short(packet)
    {motion_point, packet} = get_byte(packet)

    {position, packet} = get_coord(packet)
    {direction, packet} = get_coord(packet)
    {rotation, packet} = get_coord(packet)
    {rotate2z, packet} = get_float(packet)

    {client_tick, packet} = get_int(packet)

    {unknown, packet} = get_bool(packet)
    {item_uid, packet} = get_long(packet)
    {is_hold, _packet} = get_bool(packet)

    {hold_int, hold_string, _packet} =
      if is_hold do
        {hold_int, packet} = get_int(packet)
        {hold_string, packet} = get_ustring(packet)

        {hold_int, hold_string, packet}
      else
        {nil, nil, packet}
      end

    {:ok, character} = Managers.Character.call(session.character_id, :lookup)

    # holding an object weapon locks the skill bar to its throw skill; the
    # throw consumes the hold, any other cast is refused
    case Managers.Field.use_liftup_skill(character, skill_id, skill_level) do
      :ok ->
        skill_cast =
          Types.SkillCast.build(character, %{
            id: cast_id,
            skill_id: skill_id,
            skill_level: skill_level,
            position: position,
            direction: direction,
            rotation: rotation,
            rotate2z: rotate2z,
            motion_point: motion_point,
            server_tick: server_tick,
            client_tick: client_tick,
            item_uid: item_uid
          })

        use_cast(
          session,
          character,
          skill_cast,
          {unknown, is_hold, hold_int, hold_string},
          item_uid
        )

      # a held object weapon blocks every skill but its throw
      :error ->
        :error
    end

    session
  end

  def handle_mode(@attack, packet, session) do
    {damage_type, packet} = get_byte(packet)
    handle_damage(damage_type, packet, session)
  end

  def handle_mode(@sync, packet, _session) do
    {cast_id, packet} = get_long(packet)
    {_skill_id, packet} = get_int(packet)
    {_skill_level, packet} = get_short(packet)
    {motion_point, packet} = get_byte(packet)

    {position, packet} = get_coord(packet)
    {direction, packet} = get_coord(packet)
    {rotation, packet} = get_coord(packet)
    {_input, packet} = get_coord(packet)
    {_toggle, packet} = get_byte(packet)
    {_is_release, packet} = get_byte(packet)
    {_unk3, _packet} = get_int(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      Managers.SkillCast.update(skill_cast, %{
        motion_point: motion_point,
        position: position,
        direction: direction,
        rotation: rotation
      })

      Managers.Field.broadcast(skill_cast.caster, Packets.SkillSync.bytes(skill_cast))
    end
  end

  def handle_mode(@tick_sync, packet, _session) do
    {cast_id, packet} = get_long(packet)
    {server_tick, _packet} = get_int(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      Managers.SkillCast.update(skill_cast, %{
        server_tick: server_tick
      })
    end
  end

  def handle_mode(@cancel, packet, _session) do
    {cast_id, _packet} = get_long(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      Managers.Field.broadcast(skill_cast.caster, Packets.SkillCancel.bytes(skill_cast))
    end
  end

  # point attacks are client-authoritative visuals: the caster reports the
  # swing — with no valid target, since the actual hits arrive on the
  # target report — and the server relays the impact to everyone else,
  # who did not simulate it. Reported hits ride the target flow, which
  # applies the damage and the HP-bar records
  # TODO target-less swings need server-side detection of hittable
  # corpses in the attack range
  defp handle_damage(@point, packet, _session) do
    {cast_id, packet} = get_long(packet)
    {attack_point, packet} = get_byte(packet)
    {position, packet} = get_coord(packet)
    {direction, packet} = get_coord(packet)
    {target_count, packet} = get_byte(packet)
    {_iterations, packet} = get_int(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      skill_cast =
        Managers.SkillCast.update(skill_cast, %{
          position: position,
          direction: direction,
          attack_point: attack_point
        })

      Managers.Field.enter_battle_stance(skill_cast.caster)

      {records, _packet} = read_point_records(packet, target_count)
      relay_point_hit(skill_cast, records)
    end
  end

  defp handle_damage(@target, packet, _session) do
    {cast_id, packet} = get_long(packet)
    {attack_counter, packet} = get_int(packet)
    {_char_obj_id, packet} = get_int(packet)

    {impact_pos, packet} = get_coord(packet)
    {_impact_pos2, packet} = get_coord(packet)
    {direction, packet} = get_coord(packet)
    {attack_point, packet} = get_byte(packet)

    {target_count, packet} = get_byte(packet)
    {_, packet} = get_int(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      skill_cast =
        Managers.SkillCast.update(skill_cast, %{
          position: impact_pos,
          direction: direction,
          attack_counter: attack_counter,
          attack_point: attack_point
        })

      {reported_ids, _packet} = read_target_ids(packet, target_count)
      {prism, limit} = hit_volume(skill_cast, impact_pos, target_count)

      if friendly_attack?(skill_cast) do
        apply_friendly_attack(skill_cast, prism, limit, reported_ids)
      else
        crit? = Context.Damage.roll_crit(skill_cast.caster)
        mobs = hostile_targets(skill_cast, prism, limit, reported_ids, crit?)
        broadcast_damage(skill_cast, mobs)
      end
    end
  end

  # AoE Damage
  defp handle_damage(@splash, packet, _session) do
    {cast_id, packet} = get_long(packet)
    {attack_point, packet} = get_byte(packet)
    {_, packet} = get_int(packet)
    {_, packet} = get_int(packet)
    {position, packet} = get_coord(packet)
    {rotation, _packet} = get_coord(packet)

    with {:ok, skill_cast} <- Managers.SkillCast.get(cast_id) do
      skill_cast =
        Managers.SkillCast.update(skill_cast, %{
          attack_point: attack_point,
          position: position,
          rotation: rotation
        })

      Managers.Field.add_region_skill(skill_cast.caster, skill_cast)
    end
  end

  # one lead record plus its same-swing chain per swing: each link
  # carries the previous uid + its index while the client keeps reporting
  defp read_point_records(packet, count), do: read_point_records(packet, count, [])

  defp read_point_records(packet, 0, records), do: {records, packet}

  defp read_point_records(packet, count, records) do
    {group, packet} = read_point_lead(packet)
    read_point_records(packet, count - 1, records ++ group)
  end

  defp read_point_lead(packet) do
    {uid, packet} = get_long(packet)
    {target_id, packet} = get_int(packet)
    {unknown, packet} = get_byte(packet)
    {more, packet} = get_bool(packet)

    record = %{prev_uid: 0, uid: uid, target_id: target_id, unknown: unknown, index: 0}
    read_point_chain(packet, more, [record], uid)
  end

  defp read_point_chain(packet, false, records, _prev_uid), do: {records, packet}

  defp read_point_chain(packet, true, records, prev_uid) do
    {uid, packet} = get_long(packet)
    {target_id, packet} = get_int(packet)
    {unknown, packet} = get_byte(packet)
    {index, packet} = get_byte(packet)
    {more, packet} = get_bool(packet)

    record = %{prev_uid: prev_uid, uid: uid, target_id: target_id, unknown: unknown, index: index}
    read_point_chain(packet, more, records ++ [record], uid)
  end

  defp relay_point_hit(skill_cast, records) do
    # the field topic's subscriber is the caster's sender session, not the
    # handler process — exclude that pid or the caster sees its own swing
    # relay
    Managers.Field.broadcast_from(
      skill_cast.caster,
      Packets.SkillDamage.target(skill_cast, records),
      skill_cast.caster.sender_session_pid
    )
  end

  # damage numbers (mode 1) for server-applied target hits
  defp broadcast_damage(_skill_cast, []), do: :ok

  defp broadcast_damage(skill_cast, mobs) do
    Managers.Field.broadcast(skill_cast.caster, Packets.SkillDamage.damage(skill_cast, mobs))
  end

  # the attack doc's hit volume decides the targets when it carries one
  # (box, cylinder, frustum or hole-cylinder): the server recomputes who
  # stands inside the volume anchored at the reported impact, up to the
  # attack's target count — the client's own report is not trusted.
  # Attacks without any volume have no server-side shape; their reported
  # targets are the only source
  defp hit_volume(skill_cast, impact_pos, target_count) do
    case Types.SkillCast.attack_point(skill_cast) do
      %{range: %{type: type} = range} = attack when type in 1..4 ->
        prism = Collision.build_prism(range, impact_pos, skill_cast.rotation.z)

        limit =
          case attack[:target_count] do
            count when is_integer(count) and count > 0 -> count
            _ -> target_count
          end

        {prism, limit}

      _ ->
        {nil, target_count}
    end
  end

  # When the recompute finds nothing (a volume the data renders empty) the
  # reported live mobs stand in, so a metadata gap cannot silence a skill
  defp hostile_targets(skill_cast, nil, _limit, reported_ids, crit?),
    do: damage_reported(skill_cast, reported_ids, crit?)

  defp hostile_targets(skill_cast, prism, limit, reported_ids, crit?) do
    case Managers.Field.targets_in_prism(skill_cast.caster, prism, limit) do
      [] -> damage_reported(skill_cast, reported_ids, crit?)
      mobs -> Enum.map(mobs, &damage_mob(skill_cast, &1, crit?))
    end
  end

  defp friendly_attack?(skill_cast) do
    case Types.SkillCast.attack_point(skill_cast) do
      %{range: %{apply_target: apply_target}} ->
        Enums.ApplyTargetType.get_key(apply_target) == :friendly

      _ ->
        false
    end
  end

  # friendly attacks (heals, self recoveries such as the Heavy Gunner's
  # Reload) deal no damage: they reach the caster's allies and apply the
  # attack's effects to each one — the recovery itself rides the effect's
  # buff proc. The attack's caster flag places the caster first, last
  # (only when the allies leave room) or nowhere in the target list
  defp apply_friendly_attack(_skill_cast, _prism, limit, _reported_ids) when limit <= 0, do: :ok

  defp apply_friendly_attack(skill_cast, prism, limit, reported_ids) do
    caster = skill_cast.caster
    include_caster = Types.SkillCast.attack_point(skill_cast).range.include_caster

    targets =
      case Enums.IncludeCasterType.get_key(include_caster) do
        :priority ->
          [caster | friendly_allies(caster, prism, reported_ids, limit - 1)]

        :last ->
          allies = friendly_allies(caster, prism, reported_ids, limit)
          if length(allies) < limit, do: allies ++ [caster], else: allies

        :exclude ->
          friendly_allies(caster, prism, reported_ids, limit)
      end

    Enum.each(targets, &Managers.Field.apply_attack_effects(&1, skill_cast))
  end

  # allies that left the game between the swing and its report are skipped
  defp friendly_allies(_caster, _prism, _reported_ids, 0), do: []

  defp friendly_allies(caster, prism, reported_ids, limit) do
    caster
    |> Managers.Field.friendly_targets(prism, reported_ids, limit)
    |> Enum.flat_map(fn character_id ->
      case Managers.Character.lookup(character_id) do
        {:ok, ally} -> [ally]
        _ -> []
      end
    end)
  end

  defp damage_reported(_skill_cast, [], _crit?), do: []

  defp damage_reported(skill_cast, client_ids, crit?) do
    Enum.flat_map(client_ids, fn obj_id ->
      case Managers.Field.lookup_npc(skill_cast.caster, obj_id) do
        {:ok, %{dead?: false, type: :mob} = mob} ->
          [damage_mob(skill_cast, mob, crit?)]

        # a wild pet hit by a pet-taming attack gains taming points; taming
        # hits carry no damage records — any other skill does nothing to pets
        _ ->
          tame_pet(skill_cast, obj_id)
          []
      end
    end)
  end

  # the taming points ride the attack pet-taming property; the candy cast
  # rows (odd ids, no attacks) resolve to their functional sibling
  # (94000001 -> 94000002, 1000 points per hit). Snare skills (trap_level)
  # capture a READY pet; forced taming captures regardless of the gauge
  defp tame_pet(skill_cast, object_id) do
    attack = Types.SkillCast.attack_point(skill_cast)
    pet_taming = attack && attack[:pet_taming]
    caster_object_id = skill_cast.caster.object_id

    cond do
      pet_taming && pet_taming[:trap_level] > 0 ->
        # a snare skill hit captures a READY pet — the gauge alone never
        # captures (the client prompts "use a snare" when the gauge fills)
        Managers.Field.snare_pet(skill_cast.caster, object_id, caster_object_id)

      pet_taming && pet_taming[:forced_taming] ->
        Managers.Field.force_capture(skill_cast.caster, object_id)

      true ->
        points = taming_points_for(skill_cast)
        Managers.Field.tame_pet(skill_cast.caster, object_id, caster_object_id, points)
    end
  end

  # the snare's cast skill carries the trap property; its item is consumed
  # when the trap is thrown
  defp trap_cast?(skill_cast) do
    case Types.SkillCast.attack_point(skill_cast) do
      %{pet_taming: %{trap_level: level}} when level > 0 -> true
      _ -> false
    end
  end

  # the taming points ride the attack pet-taming property; the candy cast
  # rows (odd ids, no attacks) resolve to their functional sibling
  # (94000001 -> 94000002, 1000 points per hit)
  defp taming_points_for(skill_cast) do
    attack = Types.SkillCast.attack_point(skill_cast)

    case attack && attack[:pet_taming] do
      %{taming_point: n} when is_integer(n) -> n
      _ -> sibling_taming_points(skill_cast.skill_id + 1)
    end
  end

  defp sibling_taming_points(skill_id) do
    levels = (Ms2ex.Storage.Skills.get_meta(skill_id) || %{})[:levels] || %{}
    Enum.find_value(levels, 0, fn {_lvl, level_doc} -> attack_taming_point(level_doc) end)
  end

  defp attack_taming_point(level_doc) do
    (level_doc[:motions] || [])
    |> List.wrap()
    |> Enum.flat_map(&(&1[:attacks] || []))
    |> Enum.find_value(fn attack ->
      pt = attack[:pet_taming]
      pt && pt[:taming_point]
    end)
    |> case do
      n when is_integer(n) -> n
      _ -> 0
    end
  end

  defp read_target_ids(packet, count), do: read_target_ids(packet, count, [])

  defp read_target_ids(packet, 0, ids), do: {Enum.reverse(ids), packet}

  defp read_target_ids(packet, count, ids) do
    {obj_id, packet} = get_int(packet)
    {_unknown, packet} = get_byte(packet)
    read_target_ids(packet, count - 1, [obj_id | ids])
  end

  defp damage_mob(skill_cast, mob, crit?) do
    dmg = Context.Damage.calculate(skill_cast, mob, crit?)

    {:ok, mob} =
      Managers.Field.inflict_dmg(skill_cast.caster, dmg, mob.object_id)

    Managers.PartyServer.record_damage(skill_cast.caster, dmg.dmg)

    # on-hit effects (e.g. Flame Wave's burn) apply to the target
    Managers.Field.apply_skill_effects(skill_cast.caster, skill_cast, mob.object_id)

    # TODO Buff
    # if Types.SkillCast.element_debuff?(skill_cast) or
    #      Types.SkillCast.entity_debuff?(skill_cast) do
    #   status = Types.SkillStatus.new(skill_cast, mob.object_id, skill_cast.caster.object_id, 1)
    #   Managers.Field.add_status(skill_cast.caster, status)
    # end

    {mob, dmg}
  end

  defp use_cast(session, character, skill_cast, state, item_uid) do
    {:ok, character} = Managers.Character.call(character, {:cast_skill, skill_cast})

    cast_item = cast_item(character, item_uid)

    consumable_cast_item? =
      fishing_lure_item?(cast_item) or consumable_state_item?(cast_item)

    # pet-taming items (the candies) carry no use_item consume flag on
    # their cast skill: throwing one consumes the item itself — the snare
    # likewise (the trap is used whether or not it captures)
    if Types.SkillCast.use_item?(skill_cast) or taming_points_for(skill_cast) > 0 or
         trap_cast?(skill_cast) do
      consume_used_item(session, character, item_uid)
    end

    case Types.SkillCast.cooldown(skill_cast, Ms2ex.sync_ticks()) do
      nil ->
        :ok

      cooldown ->
        Managers.Character.call(character, {:save_skill_cooldown, cooldown})
        push(session, Packets.SkillCooldown.bytes([cooldown]))
    end

    use_packet = Packets.SkillUse.bytes(skill_cast, state)

    # battle-start sequence in the order live servers emit it:
    # skill use, battle flag, full stat refresh, casting actor state
    Managers.Field.broadcast(character, use_packet)

    if Types.SkillCast.in_battle?(skill_cast) do
      Managers.Field.broadcast(character, Packets.UserBattle.set_stance(character, true))
    end

    Managers.Field.broadcast_stats(character)
    Managers.Field.broadcast(character, Packets.ProxyGameObj.update_state(character, 16))

    if consumable_cast_item? do
      consume_used_item(session, character, item_uid)
    end

    # skill-use quest conditions track casts per skill id
    Managers.Quest.update_conditions(
      character.id,
      :skill,
      1,
      "",
      character.map_id,
      "",
      skill_cast.skill_id
    )
  end

  defp consume_used_item(session, character, item_uid) do
    case Managers.Inventory.get(character, item_uid) do
      %Ms2ex.Schema.Item{} = item ->
        consumed_item = Managers.Inventory.consume(item)
        push(session, Packets.InventoryItem.consume(consumed_item))

      _ ->
        :ok
    end
  end

  # the cast item, with its metadata loaded; nil when the cast references no
  # inventory item
  defp cast_item(_character, 0), do: nil

  defp cast_item(character, item_uid) do
    case Managers.Inventory.get(character, item_uid) do
      %Ms2ex.Schema.Item{} = item ->
        Context.Items.load_metadata(item)

      _ ->
        nil
    end
  end

  defp fishing_lure_item?(%Ms2ex.Schema.Item{metadata: %{property: %{tag: :fishing_lure}}}),
    do: true

  defp fishing_lure_item?(_item), do: false

  # a skill item whose cast toggles a client convenience state (the
  # auto-fishing and auto-performance vouchers) is consumed by its own cast
  defp consumable_state_item?(%Ms2ex.Schema.Item{} = item) do
    Context.Items.state_effects(item.metadata) != []
  end

  defp consumable_state_item?(nil), do: false
end
