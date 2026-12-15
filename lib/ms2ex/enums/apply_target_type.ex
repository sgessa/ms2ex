defmodule Ms2ex.Enums.ApplyTargetType do
  use Ms2ex.Enum, %{
    none: 0,
    hostile: 1,
    friendly: 2,
    player1: 3,
    region_buff: 5,
    region_buff2: 6,
    player4: 7,
    hungry_mobs: 8
  }
end
