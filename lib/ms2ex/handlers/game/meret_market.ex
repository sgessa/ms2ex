defmodule Ms2ex.GameHandlers.MeretMarket do
  @moduledoc """
  Browsing the premium catalog (featured pages, tabs, search, single-entry
  lookups) and buying catalog entries. The player-design sections answer with
  empty pages.
  """

  @behaviour Ms2ex.Packets.Spec

  alias Ms2ex.Context
  alias Ms2ex.Enums
  alias Ms2ex.Managers
  alias Ms2ex.Packets
  alias Ms2ex.Schema
  alias Ms2ex.Storage

  import Packets.PacketReader
  import Ms2ex.Net.SenderSession, only: [push: 2]

  @commands %{
    load_personal_listings: 11,
    load_sales: 12,
    list_item: 13,
    remove_listing: 14,
    unlist_item: 15,
    relist_item: 18,
    collect_profit: 20,
    load_designers: 22,
    add_designer: 23,
    remove_designer: 24,
    load_designer_items: 25,
    open_shop: 27,
    blueprint_clear: 28,
    find_item: 29,
    purchase: 30,
    featured: 101,
    open_ugc_shop: 102,
    search: 104,
    blueprint_search: 105
  }

  # five pages of results are sent per request
  @pages_per_request 5

  @search_spec [
    tab_id: :int,
    gender: :byte,
    job: :int,
    sort_by: :byte,
    search: :ustring,
    start_page: :int,
    _unknown_1: :int,
    _unknown_2: :byte,
    _unknown_3: :byte,
    items_per_page: :byte
  ]

  @impl true
  def commands, do: @commands

  @impl true
  def spec(27), do: @search_spec
  def spec(104), do: @search_spec ++ [section: :byte]
  def spec(101), do: [section: :byte, tab_id: :byte]

  def spec(30) do
    [
      quantity: :byte,
      premium_id: :int,
      ugc_item_id: :long,
      _unknown_1: :int,
      child_id: :int,
      _unknown_2: :long,
      item_index: :int,
      total_quantity: :int,
      _unknown_3: :int,
      gift: :bool,
      recipient: :ustring,
      message: :ustring,
      price: :long
    ]
  end

  def spec(_command), do: []

  def handle(packet, session) do
    {command, packet} = get_byte(packet)
    handle_command(command, packet, session)
  end

  defp handle_command(27, packet, session) do
    {search, _packet} = read_search(packet)
    push_items(session, search, :all)
  end

  defp handle_command(104, packet, session) do
    {search, packet} = read_search(packet)
    {section, _packet} = get_byte(packet)
    push_items(session, search, section(section))
  end

  defp handle_command(101, packet, session) do
    {section_byte, packet} = get_byte(packet)
    {tab_id, _packet} = get_byte(packet)

    entries =
      if section(section_byte) in [:all, 100_000],
        do: Storage.Tables.MeretMarket.items([tab_id]),
        else: []

    push(session, Packets.MeretMarket.featured_premium(section_byte, tab_id, entries))
  end

  defp handle_command(29, packet, session) do
    {premium?, packet} = get_bool(packet)

    if premium? do
      {id, _packet} = get_int(packet)

      case Storage.Tables.MeretMarket.item(id, 0) do
        nil -> :ok
        entry -> push(session, Packets.MeretMarket.load_items([entry], 1, 1))
      end
    else
      # TODO player-design marketplace: look up a listed design by id
      :ok
    end
  end

  defp handle_command(30, packet, session) do
    {_quantity, packet} = get_byte(packet)
    {premium_id, packet} = get_int(packet)
    {ugc_item_id, packet} = get_long(packet)
    {_unknown, packet} = get_int(packet)
    {child_id, packet} = get_int(packet)
    {_unknown, packet} = get_long(packet)
    {item_index, packet} = get_int(packet)
    {total_quantity, packet} = get_int(packet)
    {_unknown, packet} = get_int(packet)
    {gift?, packet} = get_bool(packet)
    {_recipient, packet} = get_ustring(packet)
    {_message, packet} = get_ustring(packet)
    {price, _packet} = get_long(packet)

    cond do
      # gifting is not offered: no catalog entry is giftable
      gift? ->
        :ok

      # TODO player-design marketplace purchases
      ugc_item_id > 0 ->
        :ok

      true ->
        purchase_premium(session, premium_id, child_id, item_index, total_quantity, price)
    end
  end

  defp handle_command(102, _packet, session) do
    push(session, Packets.MeretMarket.empty_featured_ugc())
  end

  defp handle_command(command, packet, session) when command in [28, 105] do
    {search, _packet} = read_search(packet)

    push(
      session,
      Packets.MeretMarket.empty_blueprints(search.items_per_page, search.start_page)
    )
  end

  defp handle_command(11, _packet, session) do
    push(session, Packets.MeretMarket.empty_personal_listings())
  end

  defp handle_command(12, _packet, session) do
    push(session, Packets.MeretMarket.empty_sales())
  end

  defp handle_command(22, _packet, session) do
    push(session, Packets.MeretMarket.empty_designers())
  end

  # TODO player-design marketplace: list/unlist/relist designs, designers, sales profit
  defp handle_command(_command, _packet, _session), do: :ok

  defp read_search(packet) do
    {tab_id, packet} = get_int(packet)
    {gender, packet} = get_byte(packet)
    {job, packet} = get_int(packet)
    {sort_by, packet} = get_byte(packet)
    {search, packet} = get_ustring(packet)
    {start_page, packet} = get_int(packet)
    {_unknown, packet} = get_int(packet)
    {_unknown, packet} = get_byte(packet)
    {_unknown, packet} = get_byte(packet)
    {items_per_page, packet} = get_byte(packet)

    search = %{
      tab_id: tab_id,
      gender: gender,
      job: job,
      sort_by: sort_by,
      search: search,
      start_page: start_page,
      items_per_page: items_per_page
    }

    {search, packet}
  end

  defp section(1), do: 100_000
  defp section(2), do: 100_001
  defp section(3), do: 110_000
  defp section(_section), do: :all

  # ---- listing ----

  defp push_items(session, search, section) do
    {page, total} = list(search, section)
    push(session, Packets.MeretMarket.load_items(page, total, search.start_page))
  end

  defp list(search, section) do
    case tab_filter(search.tab_id, section) do
      nil ->
        {[], 0}

      {tab_ids, sort_gender?, sort_job?} ->
        matches =
          section
          |> catalog_items(tab_ids)
          |> Enum.map(&{&1, Storage.Items.get_meta(&1.item_id)})
          |> Enum.filter(&matches_search?(&1, search))
          |> sort(search.sort_by, sort_gender?, sort_job?)
          |> Enum.map(&elem(&1, 0))

        {page(matches, search), length(matches)}
    end
  end

  # tab 1 is the whole catalog; any other tab must exist in the layout
  defp tab_filter(1, _section), do: {[], false, false}

  defp tab_filter(tab_id, section) do
    case Storage.Tables.MeretMarket.tab(section, tab_id) do
      nil -> nil
      tab -> {[tab_id | tab.sub_tab_ids], tab.sort_gender, tab.sort_job}
    end
  end

  defp catalog_items(110_000, _tab_ids), do: []
  defp catalog_items(_section, tab_ids), do: Storage.Tables.MeretMarket.items(tab_ids)

  defp matches_search?({_entry, meta}, search) do
    matches_name?(meta, search.search) and matches_gender?(meta, search.gender) and
      matches_job?(meta, search.job)
  end

  # item names are optional in metadata: an unnamed entry never matches a search
  defp matches_name?(meta, search) do
    case String.trim(search) do
      "" ->
        true

      term ->
        is_binary(meta[:name]) and
          String.contains?(String.downcase(meta.name), String.downcase(term))
    end
  end

  defp matches_gender?(_meta, 3), do: true

  defp matches_gender?(meta, gender),
    do: Bitwise.band(gender, gender_flag(meta.limit.gender)) != 0

  defp gender_flag(0), do: 1
  defp gender_flag(1), do: 2
  defp gender_flag(2), do: 3

  defp matches_job?(meta, job) do
    recommends = meta.limit.job_recommends

    recommends == [] or 0 in recommends or Bitwise.band(job, job_flags(recommends)) != 0
  end

  defp sort(items, sort_by, sort_gender?, sort_job?) do
    items
    |> sort_when(sort_gender?, fn {_entry, meta} -> meta.limit.gender end)
    |> sort_when(sort_job?, fn {_entry, meta} -> meta.limit.job_limits end)
    |> sort_by_price(sort_by)
  end

  defp sort_when(items, true, key), do: Enum.sort_by(items, key)
  defp sort_when(items, false, _key), do: items

  defp sort_by_price(items, 2), do: Enum.sort_by(items, fn {entry, _meta} -> entry.price end)

  defp sort_by_price(items, 3),
    do: Enum.sort_by(items, fn {entry, _meta} -> entry.price end, :desc)

  # the catalog carries no creation time or sales counts: the other sorts keep its order
  defp sort_by_price(items, _sort_by), do: items

  defp page(entries, search) do
    offset = search.start_page * search.items_per_page - search.items_per_page

    entries
    |> Enum.drop(max(offset, 0))
    |> Enum.take(@pages_per_request * search.items_per_page + min(0, offset))
  end

  defp job_flags(codes), do: Enum.reduce(codes, 0, &Bitwise.bor(job_code_flag(&1), &2))

  defp job_code_flag(0), do: 0
  defp job_code_flag(1), do: 1
  defp job_code_flag(999), do: 1
  defp job_code_flag(code), do: Bitwise.bsl(1, div(code, 10))

  # ---- purchase ----

  defp purchase_premium(session, premium_id, child_id, item_index, total_quantity, price) do
    with {:ok, character} <- Managers.Character.lookup(session.character_id),
         %{} = entry <- Storage.Tables.MeretMarket.item(premium_id, child_id),
         true <- on_sale?(entry),
         true <- level_allowed?(entry, character.level),
         true <- Bitwise.band(entry.job_requirement, character_job_flag(character)) != 0,
         true <- achievement_met?(character, entry),
         item =
           expire(
             %Schema.Item{} =
               Context.Items.drop_item(
                 entry.item_id,
                 entry.rarity,
                 entry.quantity + entry.bonus_quantity
               ),
             entry.duration_days
           ),
         :ok <- pay(session, character, entry) do
      deliver(session, character, item)

      push(
        session,
        Packets.MeretMarket.purchase(total_quantity, item_index, price, premium_id, 0)
      )
    else
      _ -> :ok
    end
  end

  defp on_sale?(entry) do
    now = System.os_time(:second)

    (entry.sale_start_time == 0 or entry.sale_start_time <= now) and
      (entry.sale_end_time == 0 or entry.sale_end_time >= now)
  end

  defp level_allowed?(entry, level) do
    (entry.require_min_level == 0 or entry.require_min_level <= level) and
      (entry.require_max_level == 0 or entry.require_max_level >= level)
  end

  defp character_job_flag(character), do: job_code_flag(Enums.Job.get_value(character.job))

  defp achievement_met?(_character, %{require_achievement_id: 0}), do: true

  defp achievement_met?(character, entry) do
    Managers.Achievement.has_achievement?(
      character.id,
      entry.require_achievement_id,
      entry.require_achievement_rank
    )
  end

  defp expire(item, days) when days > 0,
    do: %{item | expires_at: DateTime.add(DateTime.utc_now(), days, :day)}

  defp expire(item, _days), do: item

  defp pay(session, character, entry) do
    price = if entry.sale_price > 0, do: entry.sale_price, else: entry.price
    {wallet, lack_code} = wallet(Enums.MeretMarketCurrency.get_key(entry.currency_type))

    case Managers.Wallet.debit(character, wallet, price) do
      {:ok, _wallet} ->
        :ok

      {:error, :insufficient_funds} ->
        push(session, Packets.Notice.message_box(Enums.StringCode.get_value(lack_code)))
        :error
    end
  end

  defp wallet(:meso), do: {:mesos, :s_err_lack_meso}
  defp wallet(:meret), do: {:merets, :s_err_lack_merat}
  defp wallet(:red_meret), do: {:game_merets, :s_err_lack_merat_red}

  defp deliver(session, character, item) do
    case Managers.Inventory.add_item_or_mail(character, item) do
      {:ok, {:create, created}} ->
        session
        |> push(Packets.InventoryItem.add_item({:create, created}, character))
        |> push(Packets.InventoryItem.mark_item_new(created))

      {:ok, {:update, updated}} ->
        session
        |> push(Packets.InventoryItem.update_item(updated.id, updated.amount))
        |> push(Packets.InventoryItem.mark_item_new(updated))

      {:ok, {:update_and_create, {updated, _amount}, created}} ->
        session
        |> push(Packets.InventoryItem.update_item(updated.id, updated.amount))
        |> push(Packets.InventoryItem.add_item({:create, created}, character))
        |> push(Packets.InventoryItem.mark_item_new(created))

      {:mailed, _mail} ->
        :ok
    end
  end
end
