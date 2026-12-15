# Pets

Status: partially implemented. Pet metadata, the pet exp table and the
wild-pet spawn roll fields are ingested; pet items serialize their info
block; the summon flow, the pet's item bag and wild pets & taming work.
Still open: the gaps listed at the bottom (fusion/evolve, config
persistence, auto-pickup/auto-potion, feeding, pet-skin override).

## What a pet is

A pet is an item (`item_type: pet`, `:pets` tab) that can be summoned into
the field as an NPC-like actor. The item carries per-item state:

- name, exp, level, evolve points, remaining free renames
- a potion auto-use config (list of `{index, threshold, item_id}`)
- a loot filter config (8 category flags + rarity + enabled)
- the pet's item bag contents (only for `type: 0` pets — pets with slots)

Pet metadata (keyed by item id, `6001xxx`) supplies the rest:

- `type` (0 = has an item bag), `npc_id` (field actor appearance), `item_slots`
- `skill` (id + level) and `additional_effect` id/level pairs the pet applies
- movement distances: `warp`, `trace`, `battle_trace`
- animation timings: `idle`, `bore`, `summon_cast`, `tired`, `skill`
- `option_level` / `option_factor` (stat reroll), `enable_pet_extraction`,
  `taming_ai_presets`

Wild pets are spawned by mob spawn rolls (`pet_spawn_rate` on a spawn
region, with a per-map `npc_id -> pet_id` roll table and a `pet_population`
cap). They are tamed by pet-taming skill damage; owned pets are summoned
from the `:pets` tab.

## Ingest

Projected (read via `Ms2ex.Storage.Pets` / `Ms2ex.Storage.Tables.PetExp`):

1. **`pet:<item id>` set** — one doc per pet row: `id`, `name`, `type`,
   `npc_id`, `item_slots`, `enable_extraction`, `option_level`,
   `option_factor`, `ai_presets` (list), `skill` (`id`/`level`, nil when
   none), `effects` (`id`/`level` pairs), `distances` (`warp`, `trace`,
   `battle_trace`), `times` (`idle`, `bore`, `summon_cast`, `tired`,
   `skill`). Pets without a pet xml entry fall back to property-row
   distances and default timings (`idle: 70000, bore: 120000,
   skill: 13000, tired: 10000, summon_cast: 700`).
2. **Item docs** carry `property.pet_id` (0 for non-pets) — the npc-facing
   link the summon flow resolves.
3. **Map docs** carry the wild-pet roll on each `mob_spawn`:
   `pet_spawn_rate` (roll chance per spawn cycle), `pet_population` (concurrent
   cap), `pet_ids` (aligned with `npc_ids`/`weights`; 0 where that mob has no
   pet — the pet pool inherits its mob's weight).
4. **`table:petexp.xml`** — `table.levels[level][rarity]` → exp to next
   level (rarity 1 = normal .. 6 = artifact; 0 at the level cap).
5. Constants (`taming_pet_max_point`, `pet_run_speed`, `pet_pick_distance`,
   ...) already flow through the generic `table:server.constants.xml` doc —
   read via `Ms2ex.Storage.Tables.Constants.get/1`.
6. **`quest_chapter:<chapter id>` set** — `quest_ids` list per chapter; the
   maple guide and chapter-completion checks read it.
7. **`pet_npc:<npc id>` set** — `pet_id` per pet npc; npc spawns whose id
   maps here spawn wild pets.
8. Skill attacks carry the `pet_taming` block (`points`, `forced`,
   `trap_level`) on the taming candies/snares.

## Item serialization

Done. Pet items (`inventory_tab == :pets`) write their info block in the
`put_template` chain (after the ugc branch, before music/badge):
name (ustring, utf16), exp (long), evolve points (int), level (int),
has-items (bool — follows the bag's emptiness, maintained on every bag
change while summoned). State lives in `item.data.pet` and reads through
`Ms2ex.Types.ItemPet.get/1`, which falls back to defaults
(`name: "", exp: 0, level: 1, rename_remaining: 1`) for items without
pet state.

## Packets

Opcodes registered on both sides: `FIELD_ADD_PET` (0x5B),
`FIELD_REMOVE_PET` (0x5C), `SYNC_PET_TAMING_POINT` (0x5D), `RESPONSE_PET`
(0xCE), `PET_INVENTORY` (0xD0) on send; `REQUEST_PET` (0x79),
`REQUEST_PET_INVENTORY` (0x7A) on recv.

### RESPONSE_PET (0xCE) — command byte first

| cmd | name | layout after command |
| --- | --- | --- |
| 0 | summon | int owner_obj_id, int pet_obj_id, bool(true), int item_id, long item_uid, int rarity, item block |
| 1 | un_summon | int owner_obj_id, long item_uid |
| 2 | unknown | int owner_obj_id |
| 4 | rename | int owner_obj_id, ustring name, long exp, int(0), int level, short rename_remaining |
| 5 | potion_config | int owner_obj_id, byte count, [int index, float threshold, int item_id]×count |
| 6 | loot_config | int owner_obj_id, 8×bool (mesos, merets, other, currency, equipment, consumable, gemstone, dropped), int rarity, bool enabled |
| 7 | load_collection | int count, [int pet_id, short rarity]×count |
| 8 | add_collection | int pet_id, short rarity |
| 9 | load | int owner_obj_id, profile block (ustring name, long exp, int(0), int level, short rename_remaining), byte count + potion configs, loot config |
| 10 | fusion | int owner_obj_id, long exp, long item_uid |
| 11 | level_up | int owner_obj_id, int level, long item_uid |
| 12 | fusion_count | int count |
| 15 | is_summoned | bool |
| 16 | pet_info | int owner_obj_id, int item_id, long item_uid, int rarity, item block |
| 17 | evolve | int owner_obj_id, long item_uid, byte rarity, item block |
| 18 | evolve_points | int owner_obj_id, int evolve_points, long item_uid |
| 19 | error | int error code |
| 20 | master_snare | int item_id |
| 21 | unknown | int owner_obj_id, bool(true), int item_id, long item_uid, int rarity, item block |

### PET_INVENTORY (0xD0) — command byte first

| cmd | name | layout after command |
| --- | --- | --- |
| 0 | add | int item_id, long uid, short slot, int rarity, ustring(""), item block |
| 1 | remove | long uid |
| 2 | update | long uid, int amount |
| 3 | move | long dst_uid, short src_slot, long src_uid, short dst_slot |
| 4 | load | short count, [int item_id, long uid, short slot, int rarity, item block]×count |
| 6 | reset | (nothing) |

### Field packets

- `FIELD_ADD_PET` (0x5B): int obj_id, int skin_id (badge pet-skin or npc id),
  int npc_id, coord position, coord rotation, float scale, int owner_obj_id,
  npc stats block, long item_uid, byte(0), short npc level, short taming_rank,
  int(0), ustring pet name
- `FIELD_REMOVE_PET` (0x5C): int obj_id
- proxy object add-pet (command 9): int obj_id, int skin_id, int npc_id,
  bool is_dead, coord position; remove-pet (command 10): int obj_id
- `SYNC_PET_TAMING_POINT` (0x5D): int pet_obj_id, int caster_obj_id,
  int taming_points

## REQUEST_PET (0x79) — commands

| cmd | name | payload |
| --- | --- | --- |
| 0 | summon | long pet item uid |
| 1 | un_summon | long pet item uid |
| 3 | switch | long pet item uid (unsummon current, summon new) |
| 4 | rename | ustring name |
| 5 | update_potion_config | byte count, [int index, float threshold, int item_id]×count |
| 6 | update_loot_config | 8×bool, int rarity, bool enabled |
| 12 | fusion | long uid, short count, [long fodder uid, int count]× — TODO, unimplemented |
| 15 | attack | bool — TODO, unimplemented |
| 16 | unknown | long, long |
| 17 | evolve | long uid — TODO, unimplemented |
| 18 | evolve_points | long uid, short count, [long fodder uid]× — TODO, unimplemented |

## REQUEST_PET_INVENTORY (0x7A) — commands

| cmd | name | payload |
| --- | --- | --- |
| 0 | add | long item uid, short slot, int amount (deposit into pet bag) |
| 1 | remove | long item uid, short slot, int amount (withdraw) |
| 3 | move | long item uid, short dst_slot |
| 7 | load | (nothing) — client asks for the bag contents |

## Runtime behavior

Summon lifecycle:

1. Client sends summon with a pet item uid. The server resolves the item in
   the `:pets` tab and spawns the field pet (npc metadata via the item's
   `pet_id`, movement through the shared pathed-walk engine) with a
   per-field object id — map changes remove the actor and re-register it
   on the new field in the character-add path — and broadcasts
   `FIELD_ADD_PET` + proxy add.
2. The summoned pet applies its metadata `additional_effect`s and its
   collection entry is recorded (pet id -> highest rarity seen; only sent
   when it increases) and `RESPONSE_PET load` goes to the owner with
   profile + configs.
3. Despawn (un_summon, switch, logout, map change): broadcast
   `FIELD_REMOVE_PET` + proxy remove. The bag rows are database rows and
   persist where they are; the in-memory config (potions, loot filter)
   resets to defaults on the next summon.

Pet bag: deposits remove from the player inventory and add to the pet bag
(stacking where possible, error strings
`s_pet_inventory_not_sendin*`), withdrawals reverse it, moves swap within
the bag with the destination bounded by the pet's slot count. Pet items
themselves cannot be deposited into a bag
(`s_pet_inventory_not_sendin_petitem`). All of it persists keyed by the pet
item uid.

Wild pets & taming:

1. A mob spawn roll (`pet_spawn_rate`, capped by `pet_population`) may spawn
   a wild pet from the map's `pet_ids` roll table; npc spawns whose id is
   itself a pet npc stage wild pets unconditionally (tutorial maps). A wild
   pet rolls a taming rank 1..100 (green < 70, yellow < 95, red >= 95).
2. Only pet-taming skill attacks land on a wild pet — any other skill
   grazing it changes nothing. Taming hits add points (capped by
   `TamingPetMaxPoint`); points decay 200/s a second after the last hit
   from any gauge (a full gauge drains too — the capture window after the
   last hit is bounded) and sync via `SYNC_PET_TAMING_POINT`. The gauge is
   shared: hits from several players feed the same pet, with no per-tamer
   claim.
3. A snare hit captures at or above the capture gauge (8500 — the pet is
   "ready" while the gauge is in the top band), and any forced-capture
   taming hit captures regardless of the gauge. The captured pet plays its
   death animation (an hp=0 stat record, then the dead control — the
   client skips the animation without the stat record first) and drops as
   a pet field item at its position, unlocked for any player to walk over,
   with rarity `rank/25 + 1`; the inventory add happens on pickup.

## Server placement (ms2ex)

- `Ms2ex.Managers.Character.Pet` — the summoned-pet state on the
  character (volatile virtual field `character.pet`: the item out, its
  config, its metadata): summon/un_summon/rename/config decisions and
  collection unlocks. The Character manager never calls the field; the
  request handlers orchestrate char-mgr state and field registration.
- `Ms2ex.Managers.Field` + `Ms2ex.Managers.Field.Pet` — the field pet
  actor: registration (`register_pet`, shared by the add-pet call and the
  character-add path), serialization to joiners, the control stream, the
  follow movement and the wild AI. The mob spawn cycle rolls wild pets
  (`spawn_missing_mobs`); a departing pet frees its slot through
  `Npc.release_pet_slot`, which re-arms the spawn cycle like a mob death.
- `Ms2ex.GameHandlers.RequestPet` / `RequestPetInventory` — recv handlers
  + `Spec` layouts for `REQUEST_PET` / `REQUEST_PET_INVENTORY`.
- `Ms2ex.Schema.Item` — pet struct (name, exp, level, evolve points,
  rename remaining) + persistence; bag rows are inventory rows with
  `location: :pet` and `owner_item_id`.

## Quest integration

The taming flow is exercised by a tutorial quest chapter (`quest_chapter`
docs). System behaviors the quest layer relies on:

- The wild pet fires the `pet_taming` condition event when the taming
  gauge fills (not on capture), so pacify-style objectives complete
  without a snare.
- `item_exist` conditions double as turn-in consumables
  (`Managers.Quest.quest_consumables/1`): the stacks the quest asked for
  are removed at turn-in, and the completion reward can grant fresh ones
  (the tutorial's snare craft/turn-in cycle works this way).
- Turn-ins that both consume and grant items must push removal packets
  **before** the reward add packets — the reward stacks usually land in
  the slots the consumed stacks just freed, and a client that receives an
  add for a still-occupied slot drops it (items appear only after the
  next login). `Managers.Quest.handle_completion_result` orders pushes
  accordingly.
- The maple guide gates on the whole chapter being completed, not the
  first quest alone.

## Staging

1. ~~Ingest: pet metadata set, item `pet_id`, map pet-spawn fields, pet exp
   table, constants~~ — done.
2. ~~Item schema + inventory serialization of the pet block~~ — done.
3. ~~Summon/despawn flow: handlers, pet manager, field packets, collection~~ —
   done. The summoned pet's state lives on the Character manager
   (`character.pet`, no dedicated process); `REQUEST_PET` handlers
   orchestrate char-mgr state and field registration. The field registers
   the actor (`state.pets`), serializes it to joiners, and broadcasts its
   removal when the owner leaves; a map change re-registers inline in the
   character-add path (no async dance — the field asks the character
   manager and registers directly). Collection unlocks persist on
   `characters.pet_collection` (pet id -> rarity, only rarity increases
   update it) and load at login. Config (potion thresholds, loot filter)
   is held in memory only — no persistence yet.
4. ~~Pet bag: pet inventory handlers + persistence~~ — done. Bag rows are
   inventory rows (`location: :pet`, `owner_item_id` = the pet item),
   with slot swaps handled in one transaction (source slot cleared first
   — the bag's slot index is unique per owner item) and every rejection
   replying an error without touching manager state.
5. ~~Wild pets & taming: spawn rolls, taming hits, capture~~ — mostly done.
   Mob spawn rolls turn the rolled npc into a wild pet when the spawn's
   pet_ids has an entry (pet_spawn_rate per-10k roll, pet_population cap);
   wild pets spawn with a taming rank, never damage players, and their
   points decay 200/s a second after the last hit — a full gauge drains
   too, so an untrapped pet loses readiness. Taming-skill hits
   (skills carrying the pet_taming attack property, e.g. the taming
   candies 63000000 -> skill 94000001/2, 1000 points; forced-trap candy
   94000006, 9000 points + forced) sync SYNC_PET_TAMING_POINT; a snare
   hit captures at or above the capture gauge (8500) and a forced taming
   hit captures at any gauge: the pet plays its death animation and drops
   as a field item unlocked for any player; picking it up grants the pet
   item at rank/25+1 rarity. Still open: trap items
   (93xxxxxx trap_level vs rank gates) and pet-taming mastery
   (MasteryType.PetTaming).
6. ~~Wild-pet behavior~~ — done. The wild AI cascades on the taming gauge
   per the AI script's `reserved:` conditions, re-banded around the
   capture gauge (8500): below 3000 points a skittish wanderer (runaway
   hops dominate, with short approach legs and stands, weighted by the
   distance bands to the nearest player); 3000 to the capture gauge mostly
   standing; at or above the capture gauge it traces to the player and
   holds at the script's trace distance (400 units — the snare is thrown
   at the pet, and the trap's 150-unit region lands on target), the snare
   posture for the whole capture window. Movement rides the shared
   `Field.Npc.Movement` engine and the pet control stream. The script ties
   no behavior to the taming hit itself; fleeing emerges from the runaway
   weights while the gauge is low. Un-tamed wild pets despawn 2 minutes
   after their last taming hit (the window runs from the spawn for
   untouched pets) and free their spawn slot, re-arming its spawn cycle
   so the point can roll again (capturable pets are exempt from the
   sweep).
7. ~~Pet movement~~ — done. The pet follows its owner through
   `Managers.Field.Pet.follow/4` on the shared `Field.Npc.Movement`
   engine, per the pet AI script
   (`AI/Pet/AI_DefaultPetTaming.xml` preset `default`, inspectable with the
   ingest's `--probe-ai`) plus the separation warp: navmesh chase in
   the 100–1000 unit band; stand when nearer than 100 (the script plays
   idle flicks there); stand — not chase — between 1000 and the pet's
   metadata warp distance (1200 for current pets); **warp to the owner
   (floor-snapped) beyond the warp distance**. The warp is what makes the
   pet keep up across platforms and unwalkable ground. Controls serialize
   on change only, riding the same dirty-flag stream npcs use.

## Open gaps

- Fusion, evolve, and evolve-points commands are read but unimplemented
  (no server behavior; fodder items are consumed by no logic).
- Potion auto-use and loot-filter configs are in-memory only — they reset
  on every summon until persistence lands.
- The pet's auto-pickup of drops and auto-potion use are modeled only as
  synced config — no field logic consumes the loot config or potion
  thresholds yet.
- Pet feeding (pet food items raising exp) has no handler.
- The `attack` command (15) is a stub.
- An equipped `:pet_skin` badge does not override the field skin id yet
  (`skin_id` always falls back to the pet's npc id).
- Trap items (93xxxxxx `trap_level` vs taming-rank gates) and
  pet-taming mastery (MasteryType.PetTaming) are not implemented.
- Concurrent taming: several players feed the same gauge with no
  per-tamer claim on the pet.
