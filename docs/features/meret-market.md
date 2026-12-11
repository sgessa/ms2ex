# Meret Market

Status: partial — the premium catalog (featured pages, tabs, search, quantity
bundles) and buying catalog entries with merets work; the player-design
(UGC) sections answer with empty pages.

## How it works

- Handler `Ms2ex.GameHandlers.MeretMarket` (recv opcode `0x3A`, command byte
  first), builder `Ms2ex.Packets.MeretMarket` (send opcode `0x6E`). Both adopt
  `Ms2ex.Packets.Spec`, so `Net.Logger` and `Packets.Decoder` show decoded
  fields.
- Catalog data comes from two Redis documents read through
  `Ms2ex.Storage.Tables.MeretMarket`:
  - `table:server.meretmarket.xml` — `%{table: %{entries: %{"<id>" => entry}}}`;
    each entry (price, sale price, sale window, currency, job/level/achievement
    requirements, promo block, `tab_id`, `item_id`, `visible`,
    `additional_quantities` bundles) is a plain map with atom keys. Entries
    marked `visible: false` are hidden stock: they are part of the document
    but never listed, looked up or bought.
  - `table:meretmarketcategory.xml` — `%{table: %{sections: %{"<section>" =>
    %{"<tab>" => %{sort_gender, sort_job, sub_tab_ids}}}}}`.
- Commands: `27` open shop and `104` search (tab, gender, job, sort, name,
  page; five pages are returned per request), `101` featured page of a tab,
  `29` single-entry lookup, `30` purchase.
- Purchase checks the sale window, level range, job flag set (a zero set
  admits nobody) and achievement, builds the item, debits the entry's currency
  (meso, meret or red meret wallet; a shortfall shows the matching
  `s_err_lack_*` message box), then delivers the item (mailed when the bag is
  full). Gifting is refused because no catalog entry is giftable.
- Sections: byte 1 → premium (100000), 2 → red meret (100001), 3 → player
  designs (110000, always empty), anything else → every section.

- The premium section shows two tabs: Functional (40300: consumables, packs, housing construction, skill and fishing items)
  and Lifestyle (40600: every cosmetic, pet, mount, action, badge, design skin
  and instrument). The catalog lists every visible entry of the legacy premium
  table; badges are sold by 1/7/30-day period. The client never requests other
  premium tab ids; its other tab
  ids (100-300 range) belong to the player-design section.

## Still missing


- Item names are not part of the item metadata, so entries are sent with empty
  names and a name search never matches.
- Recent / popular / top-seller sorts keep the catalog order (no creation time
  or sales counts exist).
- Player-design marketplace: listing, unlisting and relisting designs,
  designers, sales profit, blueprint search and design purchases.
- Gifting.
