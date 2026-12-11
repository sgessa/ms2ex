# `Ms2ex.Storage.Tables.MeretMarket`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/storage/table/meret_market.ex#L1)

The premium catalog entries of the meret market and its tab layout.

# `item`

The listed catalog entry `id`, or its quantity bundle `sub_id` when `sub_id` is non-zero; nil when unknown or hidden.

# `items`

Catalog entries listed under any of `tab_ids`, every entry when `tab_ids` is
empty, ordered by id. Hidden entries (`visible: false`) are not part of the
listed catalog: the client draws exactly the entries the server serializes,
so visibility is decided when the catalog is assembled.

# `tab`

Tab `tab_id` of `section` (an integer section id), or of the first section holding it when `section` is `:all`.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
