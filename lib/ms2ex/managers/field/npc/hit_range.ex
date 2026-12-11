defmodule Ms2ex.Managers.Field.Npc.HitRange do
  @moduledoc false

  alias Ms2ex.Types

  # players are hit volumes: a circle of radius 10 with a 100-tall body
  @player_radius 10
  @player_height 100

  # a swing resolves against its attack's hit volume: every player standing
  # inside it takes the hit, up to the attack's target count. The volume is
  # anchored on the mob (a box or frustum projects along its facing, a
  # cylinder centers on it) and never re-orients after the cast starts
  # is the position inside the volume as oriented (the cast re-faces the
  # target, so the gate tests the volume along the direction to them)?
  @spec covered?(Types.Coord.t(), map(), map() | nil, Types.Coord.t()) :: boolean()
  def covered?(origin, rotation, range, position) do
    inside?(origin, rotation, range, position)
  end

  @spec resolve_victims(Types.FieldNpc.t(), map(), map() | nil, Types.Coord.t() | nil) :: [map()]
  def resolve_victims(npc, field_state, attack, aim \\ nil) do
    range = get_in(attack || %{}, [:range]) || %{}
    limit = target_limit(attack)

    field_state.players
    |> Map.keys()
    |> Enum.flat_map(fn character_id ->
      case get_in(field_state, [:player_positions, character_id]) do
        %{position: %Types.Coord{} = position} ->
          [
            %{
              character_id: character_id,
              object_id: field_state.players[character_id],
              position: position
            }
          ]

        _ ->
          []
      end
    end)
    |> Enum.filter(&inside?(npc.position, aim || npc.rotation, range, &1.position))
    |> Enum.take(limit)
  end

  defp target_limit(attack) do
    case get_in(attack || %{}, [:target_count]) do
      count when is_integer(count) and count > 0 -> count
      _ -> 1
    end
  end

  # the volume orientation comes from the aim the swing resolves with: the
  # caster's turn toward its target (a held facing only when the swing
  # resolves with no aim to follow)
  defp inside?(origin, rotation, range, position) do
    case range[:type] do
      1 -> in_quad?(origin, rotation, range, position, equal_widths: true)
      3 -> in_quad?(origin, rotation, range, position, equal_widths: false)
      2 -> in_cylinder?(origin, range, position, hole: false)
      4 -> in_cylinder?(origin, range, position, hole: true)
      _ -> false
    end
  end

  # box: a rectangle projecting along the mob's facing with equal widths;
  # frustum: narrows from width to end width over the distance
  defp in_quad?(origin, rotation, range, position, equal_widths: equal_widths) do
    corners = quad_corners(origin, rotation, range, equal_widths)
    point = {position.x, position.y}
    in_volume? = in_convex_quad?(point, corners) or near_edge?(point, corners, @player_radius)
    in_volume? and z_overlaps?(origin, range, position)
  end

  defp quad_corners(origin, rotation, range, equal_widths) do
    half_width = (range[:width] || 0) / 2
    half_end_width = if equal_widths, do: half_width, else: (range[:end_width] || 0) / 2
    distance = (range[:distance] || 0) + (range[:range_add_y] || 0)

    # the shape's local space is +y forward; rotating by the facing minus
    # the shape's own z offset swings it around the mob
    rotation = %{z: (rotation.z || 0) - (range[:rotate_z_degree] || 0)}

    corner = fn u, v ->
      local = struct(Types.Coord, %{x: u, y: v, z: 0})
      rotated = Types.Coord.rotate(local, rotation)
      {origin.x + rotated.x, origin.y + rotated.y}
    end

    [
      corner.(-half_width, 0),
      corner.(half_width, 0),
      corner.(half_end_width, distance),
      corner.(-half_end_width, distance)
    ]
  end

  # every corner of a convex quad turns the same way; a point inside shares
  # the winding against all four edges
  defp in_convex_quad?({px, py}, corners) do
    edges = Enum.zip(corners, Enum.drop(corners, 1) ++ [hd(corners)])

    signs =
      Enum.map(edges, fn {{ax, ay}, {bx, by}} ->
        (bx - ax) * (py - ay) - (by - ay) * (px - ax)
      end)

    Enum.all?(signs, &(&1 >= 0)) or Enum.all?(signs, &(&1 <= 0))
  end

  # the victim is a disc of radius @player_radius: a point just outside the
  # quad is still inside the capsule when an edge passes within the radius
  defp near_edge?({px, py}, corners, radius) do
    edges = Enum.zip(corners, Enum.drop(corners, 1) ++ [hd(corners)])

    Enum.any?(edges, fn {{ax, ay}, {bx, by}} ->
      dx = bx - ax
      dy = by - ay
      length_squared = dx * dx + dy * dy

      t =
        if length_squared == 0 do
          0
        else
          max(0, min(1, ((px - ax) * dx + (py - ay) * dy) / length_squared))
        end

      ex = ax + t * dx
      ey = ay + t * dy
      (px - ex) * (px - ex) + (py - ey) * (py - ey) <= radius * radius
    end)
  end

  # cylinder: everything within `distance` of the anchor; the hole variant
  # leaves the inner disc untouched (inner radius = width, outer = end
  # width) while a capsule straddling the rim still counts
  defp in_cylinder?(origin, range, position, hole: hole?) do
    ox = origin.x + (range[:range_offset_x] || 0)
    oy = origin.y + (range[:range_offset_y] || 0)
    dist_squared = (position.x - ox) * (position.x - ox) + (position.y - oy) * (position.y - oy)

    radius_ok =
      if hole? do
        in_hole_cylinder?(dist_squared, range)
      else
        dist_squared <= square((range[:distance] || 0) + @player_radius)
      end

    radius_ok and z_overlaps?(origin, range, position)
  end

  # a capsule straddling the inner rim still counts: only a body fully
  # inside the hole escapes
  defp in_hole_cylinder?(dist_squared, range) do
    inner = range[:width] || 0
    outer = (range[:end_width] || 0) + @player_radius

    dist_squared + @player_radius * @player_radius >= inner * inner and
      dist_squared <= outer * outer
  end

  defp square(value), do: value * value

  defp z_overlaps?(origin, range, position) do
    base = origin.z + (range[:range_offset_z] || 0)
    top = base + (range[:height] || 0) + (range[:range_add_z] || 0)
    base <= position.z + @player_height and top >= position.z
  end
end
