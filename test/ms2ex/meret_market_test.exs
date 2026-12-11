defmodule Ms2ex.MeretMarketTest do
  use Ms2ex.DataCase, async: false

  alias Ms2ex.GameHandlers.MeretMarket
  alias Ms2ex.Managers
  alias Ms2ex.Net
  alias Ms2ex.Packets
  alias Ms2ex.Packets.Decoder
  alias Ms2ex.Schema

  import Ms2ex.Packets.PacketWriter

  @knight_item 20_000_001
  @berserker_item 20_000_002

  setup {Mimic, :set_mimic_global}

  defp item_meta do
    %{
      stack_limit: 100,
      slot_names: [],
      option: %{constant_id: 0},
      property: %{type: 2, subtype: 2},
      limit: %{level: 0, gender: 2, job_recommends: [0], job_limits: []}
    }
  end

  defp entry(attrs) do
    Map.merge(
      %{
        id: 900,
        parent_id: 0,
        tab_id: 40_300,
        banner: "",
        banner_tag: 0,
        item_id: @knight_item,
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
        job_requirement: 2,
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

  setup do
    bundle = entry(%{id: 901, parent_id: 900, quantity: 10, price: 1_200, sale_price: 900})
    knight_only = entry(%{additional_quantities: [bundle]})

    berserker_only =
      entry(%{id: 950, tab_id: 40_600, item_id: @berserker_item, job_requirement: 4})

    stub_metadata(%{
      "item:#{@knight_item}" => item_meta(),
      "item:#{@berserker_item}" => item_meta(),
      "table:server.meretmarket.xml" => %{
        table: %{entries: %{"900" => knight_only, "950" => berserker_only}}
      },
      "table:meretmarketcategory.xml" => %{
        table: %{
          sections: %{
            "100000" => %{
              "40300" => %{sort_gender: false, sort_job: false, sub_tab_ids: []},
              "40600" => %{sort_gender: false, sort_job: false, sub_tab_ids: []}
            }
          }
        }
      }
    })

    account =
      Repo.insert!(%Schema.Account{
        username: "meret_#{System.unique_integer([:positive])}",
        password_hash: "x"
      })

    character =
      Repo.insert!(%Schema.Character{
        account_id: account.id,
        name: "Meret#{System.unique_integer([:positive])}",
        job: :knight,
        level: 10,
        map_id: 1,
        skin_color: {}
      })

    Repo.insert!(%Schema.Wallet{character_id: character.id})
    Repo.insert!(%Schema.AccountWallet{account_id: account.id, merets: 1_000})
    Repo.insert!(%Schema.InventoryTab{character_id: character.id, tab: :consumable, slots: 84})

    :ok = Managers.Inventory.start(character)
    :ok = Managers.Wallet.start(character)
    Ecto.Adapters.SQL.Sandbox.allow(Repo, self(), :erlang.whereis(:"inventories:#{character.id}"))
    Ecto.Adapters.SQL.Sandbox.allow(Repo, self(), :erlang.whereis(:"wallets:#{character.id}"))

    on_exit(fn ->
      Managers.Inventory.stop(character.id)
      Managers.Wallet.stop(character.id)
    end)

    character = %{character | sender_session_pid: self()}
    Mimic.stub(Managers.Character, :lookup, fn _id -> {:ok, character} end)

    %{
      character: character,
      session: %Net.Session{sender_pid: self(), character_id: character.id}
    }
  end

  defp search_packet(command, tab_id) do
    <<>>
    |> put_byte(command)
    |> put_int(tab_id)
    |> put_byte(3)
    |> put_int(0xFFFF)
    |> put_byte(0)
    |> put_ustring()
    |> put_int(1)
    |> put_int()
    |> put_byte()
    |> put_byte()
    |> put_byte(8)
  end

  defp purchase_packet(premium_id, child_id, price) do
    <<>>
    |> put_byte(30)
    |> put_byte(1)
    |> put_int(premium_id)
    |> put_long()
    |> put_int()
    |> put_int(child_id)
    |> put_long()
    |> put_int()
    |> put_int(1)
    |> put_int()
    |> put_bool(false)
    |> put_ustring()
    |> put_ustring()
    |> put_long(price)
  end

  defp find_item_packet(id) do
    <<>>
    |> put_byte(29)
    |> put_bool(true)
    |> put_int(id)
  end

  defp pushed(acc \\ []) do
    receive do
      {:push, packet} -> pushed([packet | acc])
    after
      0 -> Enum.reverse(acc)
    end
  end

  defp market_packets(pushed) do
    for <<0x6E::little-16, _::binary>> = packet <- pushed, do: Decoder.decode(:send, packet)
  end

  defp merets(character), do: Managers.Wallet.account_wallet(character).merets

  test "opening a tab lists the entries filed under it", %{session: session} do
    MeretMarket.handle(search_packet(27, 40_300), session)

    assert [%{command: :load_items, fields: %{count: 1, total: 1, entries: [%{id: 900}]}}] =
             market_packets(pushed())
  end

  test "an unknown tab lists nothing", %{session: session} do
    MeretMarket.handle(search_packet(27, 12_345), session)

    assert [%{command: :load_items, fields: %{count: 0, total: 0}}] = market_packets(pushed())
  end

  test "a hidden entry is not listed, looked up or bought", %{
    character: character,
    session: session
  } do
    hidden = entry(%{id: 999, visible: false, tab_id: 40_300})

    stub_metadata(%{
      "table:server.meretmarket.xml" => %{table: %{entries: %{"999" => hidden}}},
      "table:meretmarketcategory.xml" => %{
        table: %{
          sections: %{
            "100000" => %{
              "40300" => %{sort_gender: false, sort_job: false, sub_tab_ids: []}
            }
          }
        }
      }
    })

    MeretMarket.handle(search_packet(27, 40_300), session)
    assert [%{command: :load_items, fields: %{count: 0, total: 0}}] = market_packets(pushed())

    MeretMarket.handle(find_item_packet(999), session)
    MeretMarket.handle(purchase_packet(999, 0, 100), session)

    assert [] = market_packets(pushed())
    assert merets(character) == 1_000
  end

  test "buying a quantity bundle charges its price and delivers the stack", %{
    character: character,
    session: session
  } do
    MeretMarket.handle(purchase_packet(900, 901, 900), session)

    assert merets(character) == 100
    assert Repo.get_by!(Schema.AccountWallet, account_id: character.account_id).merets == 100

    assert [stack] =
             Enum.filter(Managers.Inventory.list_items(character), &(&1.item_id == @knight_item))

    assert stack.amount == 10

    assert [%{command: :purchase, fields: %{premium_id: 900, price: 900}}] =
             market_packets(pushed())
  end

  test "buying without enough merets only warns the player", %{
    character: character,
    session: session
  } do
    Managers.Wallet.set(character, :merets, 50)
    pushed()

    MeretMarket.handle(purchase_packet(900, 0, 100), session)

    assert merets(character) == 50
    assert Managers.Inventory.list_items(character) == []
    assert pushed() == [Packets.Notice.message_box(53)]
  end

  test "an entry limited to another job cannot be bought", %{
    character: character,
    session: session
  } do
    MeretMarket.handle(purchase_packet(950, 0, 100), session)

    assert merets(character) == 1_000
    assert Managers.Inventory.list_items(character) == []
    assert pushed() == []
  end
end
