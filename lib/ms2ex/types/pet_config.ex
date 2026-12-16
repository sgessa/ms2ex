defmodule Ms2ex.Types.PetConfig do
  @moduledoc """
  Per-pet auto-behaviour config the client edits while the pet is summoned:
  potion auto-use thresholds and the loot pickup filter. Held on the
  character's pet state while summoned and persisted on the pet item's
  data (`data.pet_config`); defaults apply for items never configured.
  """

  @type t :: %__MODULE__{}

  defstruct potion_config: [],
            loot_config: %{
              mesos?: true,
              merets?: true,
              other?: true,
              currency?: true,
              equipment?: true,
              consumable?: true,
              gemstone?: true,
              dropped?: true,
              rarity: 1,
              enabled?: false
            }

  @type potion :: %{
          index: integer(),
          threshold: float(),
          item_id: integer()
        }

  @spec new() :: t()
  def new, do: %__MODULE__{}

  @doc "Reads the config off an item's data map, falling back to defaults."
  @spec get(item :: map()) :: t()
  def get(%{data: %{pet_config: config}}) when is_map(config) do
    struct(__MODULE__, config)
  end

  def get(_item), do: new()

  @doc "Writes the config back into an item's data map."
  @spec put(item :: map(), t()) :: map()
  def put(item, %__MODULE__{} = config) do
    data = Map.get(item, :data) || %{}
    %{item | data: Map.put(data, :pet_config, Map.from_struct(config))}
  end
end
