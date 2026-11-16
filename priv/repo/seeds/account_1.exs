alias Ms2ex.{Context, Schema}
alias Ms2ex.Types.{Color, Hair, ItemColor, SkinColor}

{:ok, account} = Context.Accounts.create(%{username: "steve", password: "123"})

skin_color = SkinColor.build(Color.build(-82, -65, -22, -1), Color.build(-82, -65, -22, -1))

ears = Context.Items.init(10_500_001)

hair_color =
  ItemColor.build(
    Color.build(47, 47, -86, -1),
    Color.build(-37, -123, 76, -1),
    Color.build(19, 19, 96, -1),
    0
  )

hair =
  Context.Items.init(10_200_004, %{
    color: hair_color,
    data: %Hair{back_length: 0.20000000298023224, front_length: 1.0}
  })

face_color =
  ItemColor.build(
    Color.build(41, 36, -75, -1),
    Color.build(-29, -29, -9, -1),
    Color.build(2, 7, 20, -1),
    0
  )

face = Context.Items.init(10_300_014, %{color: face_color})

face_decor = Context.Items.init(10_400_002, %{data: String.duplicate(<<0>>, 16)})

top_color =
  ItemColor.build(
    Color.build(41, 36, -75, -1),
    Color.build(-29, -29, -9, -1),
    Color.build(2, 7, 20, -1),
    0
  )

top = Context.Items.init(11_400_631, %{color: top_color})

bottom_color =
  ItemColor.build(Color.build(0, 0, 0, -1), Color.build(0, 0, 0, -1), Color.build(0, 0, 0, -1), 0)

bottom = Context.Items.init(11_500_538, %{color: bottom_color})

shoes_color =
  ItemColor.build(
    Color.build(51, 59, 63, -1),
    Color.build(27, 32, 35, -1),
    Color.build(15, 18, 20, -1),
    0
  )

shoes = Context.Items.init(11_700_709, %{color: shoes_color})

staff = Context.Items.init(15_260_310, %{rarity: 5})

{:ok, char} =
  Context.Characters.create(account, %{
    name: "enki",
    level: 70,
    map_id: 2_000_023,
    title_id: 10_000_503,
    insignia_id: 33,
    job: :wizard,
    skin_color: skin_color,
    guide_records: %{}
  })

# seeding persists straight to the database; no game session exists
outfit = [
  {ears, :ER},
  {hair, :HR},
  {face, :FA},
  {face_decor, :FD},
  {top, :CL},
  {bottom, :PA},
  {shoes, :SH},
  {staff, :RH}
]

Enum.each(outfit, fn {item, equip_slot} ->
  {:ok, _item} =
    Context.Inventory.insert_item(char.id, %{item | equip_slot: equip_slot, location: :equipment})
end)

titles = [
  10_000_569,
  10_000_152,
  10_000_570,
  10_000_171,
  10_000_196,
  10_000_195,
  10_000_571,
  10_000_331,
  10_000_190,
  10_000_458,
  10_000_465,
  10_000_503,
  10_000_512,
  10_000_513,
  10_000_514,
  10_000_537,
  10_000_565,
  10_000_602,
  10_000_603,
  10_000_638,
  10_000_644
]

Enum.each(titles, &Ms2ex.Repo.insert(%Schema.CharacterTitle{character_id: char.id, title_id: &1}))

# recall scrolls — consumed automatically when summoning from the party
# menu (20300053, RecallParty) or using the guild call (20300054,
# RecallGuild); slots 2/3 sit above the shared test bag's misc-tab items
# (20302000 at slot 0, the gem bag at slot 1)
recall_scrolls = [
  {20_300_053, 2},
  {20_300_054, 3}
]

Enum.each(recall_scrolls, fn {item_id, slot} ->
  item = Context.Items.init(item_id, %{amount: 99})
  {:ok, _item} = Context.Inventory.insert_item(char.id, %{item | inventory_slot: slot})
end)
