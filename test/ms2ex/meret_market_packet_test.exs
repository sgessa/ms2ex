defmodule Ms2ex.MeretMarketPacketTest do
  use ExUnit.Case, async: true

  alias Ms2ex.Packets.Decoder
  alias Ms2ex.Packets.MeretMarket

  defp entry(attrs) do
    Map.merge(
      %{
        id: 900,
        parent_id: 0,
        tab_id: 40_300,
        banner: "",
        banner_tag: 0,
        item_id: 20_000_001,
        rarity: 1,
        quantity: 1,
        bonus_quantity: 0,
        duration_days: 0,
        sale_tag: 0,
        currency_type: 1,
        price: 120,
        sale_price: 100,
        sale_start_time: 0,
        sale_end_time: 0,
        job_requirement: 4_094,
        restock_unavailable: false,
        require_min_level: 0,
        require_max_level: 0,
        require_achievement_id: 0,
        require_achievement_rank: 0,
        pc_cafe: false,
        giftable: false,
        show_sale_time: false,
        promo_name: "",
        promo_start_time: 0,
        promo_end_time: 0,
        additional_quantities: []
      },
      attrs
    )
  end

  defp parent do
    bundle = entry(%{id: 901, parent_id: 900, quantity: 10, price: 1_200, sale_price: 900})
    entry(%{additional_quantities: [bundle]})
  end

  test "load_items carries every entry with its quantity bundles" do
    decoded = Decoder.decode(:send, MeretMarket.load_items([parent()], 1, 1))

    assert decoded.name == "MERET_MARKET"
    assert decoded.command == :load_items
    assert decoded.rest == <<>>
    assert %{count: 1, total: 1, start_page: 1, entries: [item]} = decoded.fields

    assert %{id: 900, entry: %{price: 120, sale_price: 100, tab_id: 40_300}} = item

    assert [%{id: 901, parent_id: 900, quantity: 10, sale_price: 900}] =
             item.additional_quantities
  end

  test "featured pages fill their slots in pairs" do
    decoded = Decoder.decode(:send, MeretMarket.featured_premium(1, 10, [parent()]))

    assert decoded.command == :featured_premium
    assert decoded.rest == <<>>
    assert %{section: 1, tab_id: 10, slots: 2, entries: [%{id: 900}]} = decoded.fields
  end

  test "purchase echoes the bought entry" do
    decoded = Decoder.decode(:send, MeretMarket.purchase(10, 0, 900, 900, 0))

    assert decoded.command == :purchase
    assert decoded.rest == <<>>
    assert %{total_quantity: 10, premium_id: 900, price: 900} = decoded.fields
  end

  test "player-design pages are empty" do
    assert MeretMarket.empty_featured_ugc() == <<0x6E::little-16, 102, 0::little-32>>
    assert MeretMarket.empty_sales() == <<0x6E::little-16, 12, 0::little-32>>
    assert MeretMarket.empty_designers() == <<0x6E::little-16, 22, 0>>

    assert MeretMarket.empty_personal_listings() ==
             <<0x6E::little-16, 11, 0::little-64, 0::little-32>>

    assert MeretMarket.empty_blueprints(8, 2) ==
             <<0x6E::little-16, 28, 0::little-32, 0::little-32, 8, 2::little-32>>
  end
end
