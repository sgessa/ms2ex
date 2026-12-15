defmodule Ms2ex.Packets.MeretMarket do
  @moduledoc """
  Meret Market packets: catalog pages (`load_items/3`, `featured_premium/3`),
  the purchase acknowledgement (`purchase/5`) and the empty answers for the
  player-design sections.
  """

  @behaviour Ms2ex.Packets.Spec

  import Ms2ex.Packets.PacketWriter

  alias Ms2ex.Packets.PacketReader

  @commands %{
    load_personal_listings: 11,
    load_sales: 12,
    load_designers: 22,
    load_items: 27,
    load_blueprints: 28,
    purchase: 30,
    featured_premium: 101,
    featured_ugc: 102
  }

  # Field layout of a catalog entry as written by `put_premium_entry/2`;
  # `_`-prefixed names are consumed but not reported.
  @premium_entry_layout [
    id: :int,
    _b1: :byte,
    _name: :ustring,
    _present: :bool,
    parent_id: :int,
    _i1: :int,
    _i2: :int,
    _b2: :byte,
    sale_tag: :byte,
    currency_type: :byte,
    price: :long,
    sale_price: :long,
    giftable: :bool,
    sale_start_time: :long,
    sale_end_time: :long,
    _i3: :int,
    _i4: :int,
    restock_unavailable: :bool,
    _i5: :int,
    _b3: :byte,
    require_min_level: :short,
    require_max_level: :short,
    job_requirement: :int,
    item_id: :int,
    rarity: :byte,
    quantity: :int,
    duration_days: :int,
    bonus_quantity: :int,
    tab_id: :int,
    _i6: :int,
    _b4: :byte,
    banner_tag: :int,
    banner: :string,
    _s1: :string,
    _b5: :byte,
    _b6: :byte,
    _i7: :int,
    _b7: :byte,
    require_achievement_id: :int,
    require_achievement_rank: :int,
    _i8: :int,
    pc_cafe: :bool,
    _b8: :byte,
    _i9: :int
  ]

  @doc "A page of catalog entries (with their quantity bundles), the total match count and the page it starts on."
  def load_items(entries, total, start_page) do
    packet =
      __MODULE__
      |> build()
      |> put_byte(@commands.load_items)
      |> put_int(length(entries))
      |> put_int(total)
      |> put_int(start_page)

    Enum.reduce(entries, packet, fn entry, packet ->
      packet
      |> put_bool(true)
      |> put_market_item(entry)
    end)
  end

  @doc "The featured page of a tab; its slots are filled in pairs, so an odd list ends with an empty slot."
  def featured_premium(section, tab_id, entries) do
    slots = length(entries) + rem(length(entries), 2)

    packet =
      __MODULE__
      |> build()
      |> put_byte(@commands.featured_premium)
      |> put_byte(section)
      |> put_byte(tab_id)
      |> put_byte()
      |> put_byte(slots)

    packet = Enum.reduce(entries, packet, &(&2 |> put_bool(true) |> put_market_item(&1)))

    if slots > length(entries), do: put_bool(packet, false), else: packet
  end

  @doc "Acknowledges a purchase; `price` is the amount the client sent, echoed back."
  def purchase(total_quantity, item_index, price, premium_id, ugc_item_id) do
    __MODULE__
    |> build()
    |> put_byte(@commands.purchase)
    |> put_byte(total_quantity)
    |> put_int(premium_id)
    |> put_long(ugc_item_id)
    |> put_int()
    |> put_int()
    |> put_long()
    |> put_int(item_index)
    |> put_int(total_quantity)
    |> put_int()
    |> put_bool(false)
    |> put_ustring()
    |> put_ustring()
    |> put_long(price)
    |> put_byte()
    |> put_byte()
    |> put_int()
    |> put_int()
    |> put_int()
    |> put_int()
  end

  @doc "Empty answer to the personal design listings request."
  def empty_personal_listings do
    __MODULE__
    |> build()
    |> put_byte(@commands.load_personal_listings)
    |> put_long()
    |> put_int()
  end

  @doc "Empty answer to the design sales request."
  def empty_sales do
    __MODULE__
    |> build()
    |> put_byte(@commands.load_sales)
    |> put_int()
  end

  @doc "Empty answer to the designers request."
  def empty_designers do
    __MODULE__
    |> build()
    |> put_byte(@commands.load_designers)
    |> put_byte()
  end

  @doc "Empty answer to the featured player-design page."
  def empty_featured_ugc do
    __MODULE__
    |> build()
    |> put_byte(@commands.featured_ugc)
    |> put_int()
  end

  @doc "Empty blueprint page."
  def empty_blueprints(items_per_page, start_page) do
    __MODULE__
    |> build()
    |> put_byte(@commands.load_blueprints)
    |> put_int()
    |> put_int()
    |> put_byte(items_per_page)
    |> put_int(start_page)
  end

  defp put_market_item(packet, entry) do
    packet =
      packet
      |> put_bool(false)
      |> put_int(entry.id)
      |> put_long()
      |> put_premium_entry(entry)
      |> put_bool(true)
      |> put_string(entry.promo_name)
      |> put_long(entry.promo_start_time)
      |> put_long(entry.promo_end_time)
      |> put_byte()
      |> put_bool(entry.show_sale_time)
      |> put_int()
      |> put_byte(length(entry.additional_quantities))

    Enum.reduce(entry.additional_quantities, packet, fn bundle, packet ->
      packet
      |> put_bool(true)
      |> put_premium_entry(bundle)
      |> put_bool(false)
      |> put_byte()
      |> put_byte()
    end)
  end

  # Item names are not part of the item metadata, so the name is left empty.
  defp put_premium_entry(packet, entry) do
    packet
    |> put_int(entry.id)
    |> put_byte()
    |> put_ustring()
    |> put_bool(true)
    |> put_int(entry.parent_id)
    |> put_int()
    |> put_int()
    |> put_byte()
    |> put_byte(entry.sale_tag)
    |> put_byte(entry.currency_type)
    |> put_long(entry.price)
    |> put_long(entry.sale_price)
    |> put_bool(entry.giftable)
    |> put_long(entry.sale_start_time)
    |> put_long(entry.sale_end_time)
    |> put_int()
    |> put_int()
    |> put_bool(entry.restock_unavailable)
    |> put_int()
    |> put_byte()
    |> put_short(entry.require_min_level)
    |> put_short(entry.require_max_level)
    |> put_int(entry.job_requirement)
    |> put_int(entry.item_id)
    |> put_byte(entry.rarity)
    |> put_int(entry.quantity)
    |> put_int(entry.duration_days)
    |> put_int(entry.bonus_quantity)
    |> put_int(entry.tab_id)
    |> put_int()
    |> put_byte()
    |> put_int(entry.banner_tag)
    |> put_string(entry.banner)
    |> put_string()
    |> put_byte()
    |> put_byte()
    |> put_int()
    |> put_byte()
    |> put_int(entry.require_achievement_id)
    |> put_int(entry.require_achievement_rank)
    |> put_int()
    |> put_bool(entry.pc_cafe)
    |> put_byte()
    |> put_int()
  end

  @impl true
  def commands, do: @commands

  @impl true
  def spec(27) do
    [count: :int, total: :int, start_page: :int, entries: &read_entries/1]
  end

  def spec(101) do
    [
      section: :byte,
      tab_id: :byte,
      _unknown: :byte,
      slots: :byte,
      entries: &read_featured/1
    ]
  end

  def spec(30) do
    [
      total_quantity: :byte,
      premium_id: :int,
      ugc_item_id: :long,
      _unknown_1: :int,
      _unknown_2: :int,
      _unknown_3: :long,
      item_index: :int,
      _total_quantity: :int,
      _unknown_4: :int,
      gift: :bool,
      _recipient: :ustring,
      _message: :ustring,
      price: :long,
      _unknown_5: :byte,
      _unknown_6: :byte,
      _unknown_7: :int,
      _unknown_8: :int,
      _unknown_9: :int,
      _unknown_10: :int
    ]
  end

  def spec(_command), do: []

  defp read_entries(packet), do: read_entries(packet, [])

  defp read_entries(<<>>, acc), do: {Enum.reverse(acc), <<>>}

  defp read_entries(packet, acc) do
    {true, packet} = PacketReader.get_bool(packet)
    {entry, packet} = read_market_item(packet)
    read_entries(packet, [entry | acc])
  end

  defp read_featured(packet), do: read_featured(packet, [])

  defp read_featured(<<>>, acc), do: {Enum.reverse(acc), <<>>}

  defp read_featured(packet, acc) do
    case PacketReader.get_bool(packet) do
      {false, packet} ->
        {Enum.reverse(acc), packet}

      {true, packet} ->
        {entry, packet} = read_market_item(packet)
        read_featured(packet, [entry | acc])
    end
  end

  defp read_market_item(packet) do
    {head, packet} = read_layout(packet, _ugc: :bool, id: :int, _long: :long)
    {entry, packet} = read_layout(packet, @premium_entry_layout)

    {promo, packet} =
      read_layout(packet,
        _promo: :bool,
        promo_name: :string,
        promo_start_time: :long,
        promo_end_time: :long,
        _b: :byte,
        show_sale_time: :bool,
        _i: :int
      )

    {count, packet} = PacketReader.get_byte(packet)
    {bundles, packet} = read_bundles(packet, count, [])

    item =
      head
      |> Map.put(:entry, entry)
      |> Map.merge(promo)
      |> Map.put(:additional_quantities, bundles)

    {item, packet}
  end

  defp read_bundles(packet, 0, acc), do: {Enum.reverse(acc), packet}

  defp read_bundles(packet, count, acc) do
    {_present, packet} = PacketReader.get_bool(packet)
    {bundle, packet} = read_layout(packet, @premium_entry_layout)
    {_flag, packet} = PacketReader.get_bool(packet)
    {_b1, packet} = PacketReader.get_byte(packet)
    {_b2, packet} = PacketReader.get_byte(packet)
    read_bundles(packet, count - 1, [bundle | acc])
  end

  defp read_layout(packet, layout) do
    Enum.reduce(layout, {%{}, packet}, fn {name, type}, {acc, packet} ->
      {value, packet} = apply(PacketReader, :"get_#{type}", [packet])

      acc =
        if match?("_" <> _, Atom.to_string(name)), do: acc, else: Map.put(acc, name, value)

      {acc, packet}
    end)
  end
end
