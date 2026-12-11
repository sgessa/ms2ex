# A bag of test items for every seeded character: mounts to ride, unequipped
# gear to try on, and consumables / misc stacks to use.

alias Ms2ex.{Context, Repo, Schema}

test_bag = [
  # mounts
  {:mount, 50_600_001},
  {:mount, 50_600_002},
  # gear
  {:gear, 11_800_001},
  {:gear, 12_000_001},
  # spare weapons (wizard staff / thief dagger)
  {:gear, 15_200_001},
  {:gear, 13_100_001},
  # consumables & misc
  # basic HP/SP potions — consumable-tab items ({type 2, subtype 2});
  # 20300001 sits in the misc tab ({type 4, subtype 15}) like every other
  # misc item, so it is not a potion for bag-layout purposes
  {:consumable, 20_000_013, 99},
  {:consumable, 20_000_014, 99},
  # 20_300_002 welcome pack — no drop table content on this client
  {:consumable, 20_302_000, 3},
  {:misc, 59_200_001, 99},
  # recall scrolls — consumed automatically when summoning from the party
  # menu (20300053, RecallParty) or using the guild call (20300054,
  # RecallGuild)
  {:misc, 20_300_053, 99},
  {:misc, 20_300_054, 99}
]

# seeding persists straight to the database; bag slots fill in insertion
# order, tracked per tab across the bag
next_slot = fn slots, item ->
  tab = Ms2ex.Types.Item.inventory_tab(item.metadata)
  slot = Map.get(slots, tab, 0)
  {slot, Map.put(slots, tab, slot + 1)}
end

Schema.Character
|> Repo.all()
|> Enum.each(fn character ->
  Enum.reduce(test_bag, %{}, fn
    {_kind, item_id}, slots ->
      item = Context.Items.init(item_id, %{rarity: 4, amount: 1})
      {slot, slots} = next_slot.(slots, item)
      {:ok, _item} = Context.Inventory.insert_item(character.id, %{item | inventory_slot: slot})
      slots

    {_kind, item_id, amount}, slots ->
      item = Context.Items.init(item_id, %{rarity: 4, amount: amount})
      {slot, slots} = next_slot.(slots, item)
      {:ok, _item} = Context.Inventory.insert_item(character.id, %{item | inventory_slot: slot})
      slots
  end)
end)
