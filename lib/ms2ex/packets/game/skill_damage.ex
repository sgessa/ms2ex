defmodule Ms2ex.Packets.SkillDamage do
  @behaviour Ms2ex.Packets.Spec

  alias Ms2ex.Packets
  alias Ms2ex.Packets.PacketReader

  import Packets.PacketWriter

  @modes %{target: 0x0, damage: 0x1, region: 0x5}

  def commands, do: @modes

  # point attacks are resolved client-side: the caster reports each hit and
  # this relay shows everyone else the impact (chained records share one
  # swing via prev_uid/index; the lead record sends both as zero)
  def target(skill_cast, records) do
    caster = skill_cast.caster

    __MODULE__
    |> build()
    |> put_byte(@modes.target)
    |> put_long(skill_cast.id)
    |> put_int(caster.object_id)
    |> put_int(skill_cast.skill_id)
    |> put_short(skill_cast.skill_level)
    |> put_byte(skill_cast.motion_point)
    |> put_byte(skill_cast.attack_point)
    |> put_short_coord(skill_cast.position)
    |> put_coord(skill_cast.direction)
    |> put_bool(true)
    |> put_int(skill_cast.server_tick)
    |> put_byte(length(records))
    |> reduce(records, fn record, packet ->
      packet
      |> put_long(record.prev_uid)
      |> put_long(record.uid)
      |> put_int(record.target_id)
      |> put_byte(record.unknown)
      |> put_byte(record.index)
    end)
  end

  def damage(skill_cast, mobs) do
    caster = skill_cast.caster

    __MODULE__
    |> build()
    |> put_byte(@modes.damage)
    # SkillUid: the damage record carries no cast reference; TargetUid links
    # the hit to the target (caster object id in the high dword + per-attack
    # counter in the low dword), which the client's HP-bar logic keys on
    |> put_long(0)
    |> put_long(caster.object_id * 0x1_0000_0000 + (skill_cast.attack_counter || 0))
    |> put_int(caster.object_id)
    |> put_int(skill_cast.skill_id)
    |> put_short(skill_cast.skill_level)
    |> put_byte(skill_cast.motion_point)
    |> put_byte(skill_cast.attack_point)
    |> put_short_coord(skill_cast.position)
    |> put_short_coord(skill_cast.direction)
    |> put_byte(length(mobs))
    |> reduce(mobs, fn {mob, effect}, packet ->
      packet
      |> put_int(mob.object_id)
      # one damage entry: [type, amount]
      |> put_byte(0x1)
      |> put_byte(if(effect.crit?, do: 0x1, else: 0x0))
      |> put_long(effect.dmg)
    end)
  end

  # mob → player attack record: spawns the client's projectile visuals. One
  # packet per magic-path segment, broadcast before the damage numbers; the
  # target record homes the projectile to the player when the attack's arrow
  # overlaps. Npc casts carry no cast uid and sit on motion/attack point 0
  def mob_target(hit, target_id) do
    __MODULE__
    |> build()
    |> put_byte(@modes.target)
    |> put_long(hit[:cast_uid] || 0)
    |> put_int(hit.caster_object_id)
    |> put_int(hit.skill_id)
    |> put_short(hit.skill_level)
    |> put_byte(hit[:motion_point] || 0)
    |> put_byte(hit[:attack_point] || 0)
    |> put_short_coord(hit.position)
    |> put_coord(hit.direction)
    |> put_bool(true)
    |> put_int(hit.server_tick)
    |> put_byte(1)
    |> put_long(0)
    |> put_long(2 + (hit[:target_index] || 0))
    |> put_int(target_id)
    |> put_byte(0)
    |> put_byte(0)
  end

  # a region skill's hit: the client's HP update keys on the TARGET record's
  # uid chain (source id in the high dword, target index in the low), with
  # the region damage record carrying the numbers. Both are broadcast once
  # per region fire; a damage record alone leaves the mob's HP bar stale
  def region_target(skill_cast, source_id, mobs, server_tick) do
    __MODULE__
    |> build()
    |> put_byte(@modes.target)
    |> put_long(0)
    |> put_int(skill_cast.caster.object_id)
    |> put_int(skill_cast.skill_id)
    |> put_short(skill_cast.skill_level)
    |> put_byte(0)
    |> put_byte(0)
    |> put_short_coord(skill_cast.position)
    |> put_coord(skill_cast.direction || zero())
    |> put_bool(true)
    |> put_int(server_tick)
    |> put_byte(length(mobs))
    |> reduce(Enum.with_index(mobs), fn {{mob, _effect}, index}, packet ->
      packet
      |> put_long(0)
      |> put_long(source_id * 0x1_0000_0000 + index)
      |> put_int(mob.object_id)
      |> put_byte(0)
      |> put_byte(index)
    end)
  end

  def region(skill_cast, source_id, mobs) do
    attack_point = Map.get(skill_cast, :attack_point) || 0

    __MODULE__
    |> build()
    |> put_byte(@modes.region)
    |> put_long(0)
    |> put_int(source_id)
    |> put_int(source_id)
    |> put_byte(attack_point)
    |> put_byte(length(mobs))
    |> reduce(mobs, fn {mob, effect}, packet ->
      packet
      |> put_int(mob.object_id)
      |> put_byte(0x1)
      |> put_short_coord(mob.position)
      |> put_coord(effect[:direction] || zero())
      |> put_byte(if(effect.crit?, do: 0x1, else: 0x0))
      |> put_long(effect.dmg)
    end)
  end

  defp zero, do: %{x: 0.0, y: 0.0, z: 0.0}

  # mob → player hit: identical damage layout with the mob as caster; the
  # fields arrive pre-resolved from the field's battle tick
  def mob_hit(hit) do
    __MODULE__
    |> build()
    |> put_byte(@modes.damage)
    # the first two longs are the client's flight-model destroy key: the
    # cast the release record named, and the release record's own uid —
    # the pair the client filed the seed under, repeated here so its
    # damage handler destroys the seed that dealt this hit
    |> put_long(hit[:cast_uid] || hit.caster_object_id * 0x1_0000_0000 + hit.attack_counter)
    |> put_long(2 + (hit[:target_index] || 0))
    |> put_int(hit.caster_object_id)
    |> put_int(hit.skill_id)
    |> put_short(hit.skill_level)
    |> put_byte(hit[:motion_point] || 0)
    |> put_byte(hit[:attack_point] || 0)
    |> put_short_coord(hit.position)
    |> put_short_coord(hit.direction)
    |> put_byte(1)
    |> put_int(hit.target_object_id)
    |> put_byte(0x1)
    |> put_byte(0x0)
    |> put_long(hit.dmg)
  end

  # heal record layout: [caster][target][owner][hp][sp][ep] + animate flag;
  # unused amounts stay zero
  def heal(record) do
    __MODULE__
    |> build()
    |> put_byte(0x4)
    |> put_int(record.caster_id)
    |> put_int(record.target_id)
    |> put_int(record.owner_id)
    |> put_int(Map.get(record, :hp_amount, 0))
    |> put_int(Map.get(record, :sp_amount, 0))
    |> put_int(Map.get(record, :ep_amount, 0))
    |> put_bool(true)
  end

  # dot record layout: [caster][target][proc][type][hp]; hp is negative
  def dot_damage(record) do
    __MODULE__
    |> build()
    |> put_byte(0x3)
    |> put_int(record.caster_id)
    |> put_int(record.target_id)
    |> put_int(record.proc_count)
    |> put_byte(record.type)
    |> put_int(record.hp_amount)
  end

  # tile record: a map-placed skill zone hitting targets. SkillUid is unused
  # (0); each target carries a short-coord block position, a float direction,
  # and its damage entries (type byte + amount)
  def tile(record) do
    __MODULE__
    |> build()
    |> put_byte(0x6)
    |> put_long(0)
    |> put_int(record.skill_id)
    |> put_short(record.skill_level)
    |> put_byte(length(record.targets))
    |> reduce(record.targets, fn target, packet ->
      packet
      |> put_int(target.object_id)
      |> put_byte(length(target.damages))
      |> put_short_coord(target.position)
      |> put_coord(target.direction)
      |> reduce(target.damages, fn {type, amount}, packet ->
        packet
        |> put_byte(type)
        |> put_long(amount)
      end)
    end)
  end

  # wire layouts for the debug decoder: a release record's target list and
  # a damage record's victim list repeat per entry, so both ride a reader
  # fun that consumes the whole list in one field
  def spec(0x0) do
    [
      cast_uid: :long,
      owner_id: :int,
      skill_id: :int,
      skill_level: :short,
      motion_point: :byte,
      attack_point: :byte,
      position: :short_coord,
      direction: :coord,
      animate: :bool,
      server_tick: :int,
      targets: &read_target_records/1
    ]
  end

  def spec(0x1) do
    [
      skill_uid: :long,
      target_uid: :long,
      caster_id: :int,
      skill_id: :int,
      skill_level: :short,
      motion_point: :byte,
      attack_point: :byte,
      position: :short_coord,
      direction: :short_coord,
      victims: &read_victim_records/1
    ]
  end

  def spec(_command), do: []

  defp read_target_records(packet) do
    {count, packet} = PacketReader.get_byte(packet)

    {records, packet} =
      Enum.map_reduce(1..count//1, packet, fn _i, packet ->
        {prev_uid, packet} = PacketReader.get_long(packet)
        {uid, packet} = PacketReader.get_long(packet)
        {target_id, packet} = PacketReader.get_int(packet)
        {_unknown, packet} = PacketReader.get_byte(packet)
        {index, packet} = PacketReader.get_byte(packet)

        {%{prev_uid: prev_uid, uid: uid, target_id: target_id, index: index}, packet}
      end)

    {records, packet}
  end

  defp read_victim_records(packet) do
    {count, packet} = PacketReader.get_byte(packet)

    {records, packet} =
      Enum.map_reduce(1..count//1, packet, fn _i, packet ->
        {victim_id, packet} = PacketReader.get_int(packet)
        {hit_count, packet} = PacketReader.get_byte(packet)

        {hits, packet} =
          Enum.map_reduce(1..hit_count//1, packet, fn _j, packet ->
            {type, packet} = PacketReader.get_byte(packet)
            {amount, packet} = PacketReader.get_long(packet)
            {%{type: type, amount: amount}, packet}
          end)

        {%{victim_id: victim_id, hits: hits}, packet}
      end)

    {records, packet}
  end
end
