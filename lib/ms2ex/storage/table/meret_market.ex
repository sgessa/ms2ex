defmodule Ms2ex.Storage.Tables.MeretMarket do
  @moduledoc """
  The premium catalog entries of the meret market and its tab layout.
  """

  alias Ms2ex.Storage

  @doc """
  Catalog entries listed under any of `tab_ids`, every entry when `tab_ids` is
  empty, ordered by id. Hidden entries (`visible: false`) are not part of the
  listed catalog: the client draws exactly the entries the server serializes,
  so visibility is decided when the catalog is assembled.
  """
  def items(tab_ids) do
    entries()
    |> Map.values()
    |> Enum.filter(&(listed?(&1) and (tab_ids == [] or &1.tab_id in tab_ids)))
    |> Enum.sort_by(& &1.id)
  end

  @doc "The listed catalog entry `id`, or its quantity bundle `sub_id` when `sub_id` is non-zero; nil when unknown or hidden."
  def item(id, 0), do: entries() |> Map.get(to_string(id)) |> listed_entry()

  def item(id, sub_id) do
    case item(id, 0) do
      nil -> nil
      entry -> Enum.find(entry.additional_quantities, &(&1.id == sub_id))
    end
  end

  # hidden entries stay in the document for audit and policy changes, but are
  # never listed, looked up or bought
  defp listed_entry(%{visible: false}), do: nil
  defp listed_entry(entry), do: entry

  defp listed?(%{visible: false}), do: false
  defp listed?(_entry), do: true

  @doc "Tab `tab_id` of `section` (an integer section id), or of the first section holding it when `section` is `:all`."
  def tab(:all, tab_id) do
    sections()
    |> Enum.sort_by(fn {section_id, _tabs} -> String.to_integer(section_id) end)
    |> Enum.find_value(fn {_section_id, tabs} -> Map.get(tabs, to_string(tab_id)) end)
  end

  def tab(section, tab_id), do: get_in(sections(), [to_string(section), to_string(tab_id)])

  defp entries, do: Storage.get(:table, "server.meretmarket.xml").table.entries
  defp sections, do: Storage.get(:table, "meretmarketcategory.xml").table.sections
end
