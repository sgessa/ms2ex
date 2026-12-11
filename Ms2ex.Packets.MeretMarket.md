# `Ms2ex.Packets.MeretMarket`
[🔗](https://github.com/sgessa/ms2ex/blob/main/lib/ms2ex/packets/game/meret_market.ex#L1)

Meret Market packets: catalog pages (`load_items/3`, `featured_premium/3`),
the purchase acknowledgement (`purchase/5`) and the empty answers for the
player-design sections.

# `empty_blueprints`

Empty blueprint page.

# `empty_designers`

Empty answer to the designers request.

# `empty_featured_ugc`

Empty answer to the featured player-design page.

# `empty_personal_listings`

Empty answer to the personal design listings request.

# `empty_sales`

Empty answer to the design sales request.

# `featured_premium`

The featured page of a tab; its slots are filled in pairs, so an odd list ends with an empty slot.

# `load_items`

A page of catalog entries (with their quantity bundles), the total match count and the page it starts on.

# `purchase`

Acknowledges a purchase; `price` is the amount the client sent, echoed back.

---

*Consult [api-reference.md](api-reference.md) for complete listing*
