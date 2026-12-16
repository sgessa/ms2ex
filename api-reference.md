# MS2EX v0.1.0 - API Reference

## Modules

- [Ms2ex](Ms2ex.md)
- [Ms2ex.Collision](Ms2ex.Collision.md): Attack hit volumes. A skill attack's range doc describes a prism: a
polygon footprint (box, cylinder, frustum or hole-cylinder) projected
from an anchor position along a facing angle and raised over a height
band. A position is inside the prism when its footprint point falls
within the polygon and its height within the band.
- [Ms2ex.Commands](Ms2ex.Commands.md)
- [Ms2ex.Constants](Ms2ex.Constants.md)
- [Ms2ex.EctoTypes.Term](Ms2ex.EctoTypes.Term.md)
- [Ms2ex.EctoTypes.TransferFlags](Ms2ex.EctoTypes.TransferFlags.md)
- [Ms2ex.Enum](Ms2ex.Enum.md)
- [Ms2ex.Formulas.AttackStats](Ms2ex.Formulas.AttackStats.md)
- [Ms2ex.Formulas.BaseStats](Ms2ex.Formulas.BaseStats.md)
- [Ms2ex.Formulas.Gathering](Ms2ex.Formulas.Gathering.md): Gathering success rate, ported from the client's
`calcGatheringObjectSuccessRate`.
- [Ms2ex.Formulas.GearScore](Ms2ex.Formulas.GearScore.md)
- [Ms2ex.Formulas.ItemBasicStats](Ms2ex.Formulas.ItemBasicStats.md)
- [Ms2ex.Formulas.ItemDefense](Ms2ex.Formulas.ItemDefense.md)
- [Ms2ex.Formulas.ItemEnchant](Ms2ex.Formulas.ItemEnchant.md)
- [Ms2ex.Formulas.ItemRates](Ms2ex.Formulas.ItemRates.md)
- [Ms2ex.Formulas.ItemStaticStats](Ms2ex.Formulas.ItemStaticStats.md)
- [Ms2ex.Formulas.ItemWeaponAttack](Ms2ex.Formulas.ItemWeaponAttack.md)
- [Ms2ex.Formulas.Shop](Ms2ex.Formulas.Shop.md): Vendor shop pricing: what an npc pays for a sold item and how instant
restock prices escalate with repeated restocks.

- [Ms2ex.GameHandlers.Achievement](Ms2ex.GameHandlers.Achievement.md)
- [Ms2ex.GameHandlers.BadgeEquip](Ms2ex.GameHandlers.BadgeEquip.md)
- [Ms2ex.GameHandlers.CharacterInfo](Ms2ex.GameHandlers.CharacterInfo.md)
- [Ms2ex.GameHandlers.ChatSticker](Ms2ex.GameHandlers.ChatSticker.md)
- [Ms2ex.GameHandlers.Dismantle](Ms2ex.GameHandlers.Dismantle.md)
- [Ms2ex.GameHandlers.DpsMode](Ms2ex.GameHandlers.DpsMode.md)
- [Ms2ex.GameHandlers.Emote](Ms2ex.GameHandlers.Emote.md)
- [Ms2ex.GameHandlers.EquipItem](Ms2ex.GameHandlers.EquipItem.md)
- [Ms2ex.GameHandlers.FallDamage](Ms2ex.GameHandlers.FallDamage.md)
- [Ms2ex.GameHandlers.FileHash](Ms2ex.GameHandlers.FileHash.md)
- [Ms2ex.GameHandlers.Fishing](Ms2ex.GameHandlers.Fishing.md): Fishing requests: casting a rod, dropping the line on a water tile,
resolving the bite and reeling in.

- [Ms2ex.GameHandlers.Friend](Ms2ex.GameHandlers.Friend.md)
- [Ms2ex.GameHandlers.GroupChat](Ms2ex.GameHandlers.GroupChat.md)
- [Ms2ex.GameHandlers.GuideObjectSync](Ms2ex.GameHandlers.GuideObjectSync.md): Movement of a guide object (the fishing bobber). Only its owner controls it,
so the server relays the states to the rest of the field and follows along
with the last one.

- [Ms2ex.GameHandlers.GuideRecord](Ms2ex.GameHandlers.GuideRecord.md)
- [Ms2ex.GameHandlers.Guild](Ms2ex.GameHandlers.Guild.md): Handler for Guild packet requests (RecvOp 0x4C).

- [Ms2ex.GameHandlers.Helper.Friend](Ms2ex.GameHandlers.Helper.Friend.md)
- [Ms2ex.GameHandlers.Helper.ItemBox](Ms2ex.GameHandlers.Helper.ItemBox.md): Item box opening: resolves the box's function parameters against the
server drop tables, rolls the contents for the opening character, grants
them, and consumes the box (plus any key items) per open.
- [Ms2ex.GameHandlers.Helper.Party](Ms2ex.GameHandlers.Helper.Party.md)
- [Ms2ex.GameHandlers.Helper.Recall](Ms2ex.GameHandlers.Helper.Recall.md): Shared resolution for summon (recall) prompts: what the summoning member
contributes to a request, and which group members are promptable.

- [Ms2ex.GameHandlers.Helper.Session](Ms2ex.GameHandlers.Helper.Session.md)
- [Ms2ex.GameHandlers.Insignia](Ms2ex.GameHandlers.Insignia.md)
- [Ms2ex.GameHandlers.InteractObject](Ms2ex.GameHandlers.InteractObject.md): Player interactions with field objects (weeds, telescopes, gathering
nodes, ...). The client opens the interaction with Start and completes it
with End; End is what counts towards interact-object quest conditions.

- [Ms2ex.GameHandlers.Inventory](Ms2ex.GameHandlers.Inventory.md)
- [Ms2ex.GameHandlers.ItemLock](Ms2ex.GameHandlers.ItemLock.md)
- [Ms2ex.GameHandlers.Job](Ms2ex.GameHandlers.Job.md)
- [Ms2ex.GameHandlers.KeyTable](Ms2ex.GameHandlers.KeyTable.md)
- [Ms2ex.GameHandlers.Liftable](Ms2ex.GameHandlers.Liftable.md)
- [Ms2ex.GameHandlers.LoadUgcMap](Ms2ex.GameHandlers.LoadUgcMap.md)
- [Ms2ex.GameHandlers.Mail](Ms2ex.GameHandlers.Mail.md)
- [Ms2ex.GameHandlers.Mastery](Ms2ex.GameHandlers.Mastery.md): Life skill requests: claiming the reward box of a mastery grade and
crafting a mastery recipe at a workbench.

- [Ms2ex.GameHandlers.MeretMarket](Ms2ex.GameHandlers.MeretMarket.md): Browsing the premium catalog (featured pages, tabs, search, single-entry
lookups) and buying catalog entries. The player-design sections answer with
empty pages.

- [Ms2ex.GameHandlers.MyInfo](Ms2ex.GameHandlers.MyInfo.md): The motto shown on the player's profile and above their head.

- [Ms2ex.GameHandlers.NpcTalk](Ms2ex.GameHandlers.NpcTalk.md): NPC interaction flow (talk + quest selection).
- [Ms2ex.GameHandlers.Party](Ms2ex.GameHandlers.Party.md)
- [Ms2ex.GameHandlers.PartySearch](Ms2ex.GameHandlers.PartySearch.md)
- [Ms2ex.GameHandlers.PickupItem](Ms2ex.GameHandlers.PickupItem.md)
- [Ms2ex.GameHandlers.PickupMoney](Ms2ex.GameHandlers.PickupMoney.md)
- [Ms2ex.GameHandlers.PlayInstrument](Ms2ex.GameHandlers.PlayInstrument.md): Instrument performances: freestyle improvising, playing music scores and
reading a composed score's notes.
- [Ms2ex.GameHandlers.PremiumClub](Ms2ex.GameHandlers.PremiumClub.md)
- [Ms2ex.GameHandlers.Quest](Ms2ex.GameHandlers.Quest.md)
- [Ms2ex.GameHandlers.RecallUser](Ms2ex.GameHandlers.RecallUser.md)
- [Ms2ex.GameHandlers.RequestChangeChannel](Ms2ex.GameHandlers.RequestChangeChannel.md)
- [Ms2ex.GameHandlers.RequestChangeField](Ms2ex.GameHandlers.RequestChangeField.md)
- [Ms2ex.GameHandlers.RequestCube](Ms2ex.GameHandlers.RequestCube.md)
- [Ms2ex.GameHandlers.RequestItemBox](Ms2ex.GameHandlers.RequestItemBox.md): Opens an item box. The client addresses the box by its item id (not the
inventory uid), sends how many copies to open and, for select boxes, the
picked entry index as a string.

- [Ms2ex.GameHandlers.RequestItemStorage](Ms2ex.GameHandlers.RequestItemStorage.md): Bank storage requests: deposit, withdraw, move, mesos, expansion, sort,
delete. The load request opens the storage (starting its process), the
close request stops it.

- [Ms2ex.GameHandlers.RequestPet](Ms2ex.GameHandlers.RequestPet.md)
- [Ms2ex.GameHandlers.RequestPetInventory](Ms2ex.GameHandlers.RequestPetInventory.md)
- [Ms2ex.GameHandlers.RequestQuit](Ms2ex.GameHandlers.RequestQuit.md)
- [Ms2ex.GameHandlers.RequestTimeSync](Ms2ex.GameHandlers.RequestTimeSync.md)
- [Ms2ex.GameHandlers.RequestTutorialItem](Ms2ex.GameHandlers.RequestTutorialItem.md)
- [Ms2ex.GameHandlers.RequestWorldMap](Ms2ex.GameHandlers.RequestWorldMap.md)
- [Ms2ex.GameHandlers.ResponseClientSyncTick](Ms2ex.GameHandlers.ResponseClientSyncTick.md)
- [Ms2ex.GameHandlers.ResponseFieldEnter](Ms2ex.GameHandlers.ResponseFieldEnter.md)
- [Ms2ex.GameHandlers.ResponseKey](Ms2ex.GameHandlers.ResponseKey.md)
- [Ms2ex.GameHandlers.ResponseVersion](Ms2ex.GameHandlers.ResponseVersion.md)
- [Ms2ex.GameHandlers.Revival](Ms2ex.GameHandlers.Revival.md)
- [Ms2ex.GameHandlers.Ride](Ms2ex.GameHandlers.Ride.md)
- [Ms2ex.GameHandlers.RideSync](Ms2ex.GameHandlers.RideSync.md)
- [Ms2ex.GameHandlers.Shop](Ms2ex.GameHandlers.Shop.md): Vendor shop requests: buy, sell, buy-back and restock on the open shop.

- [Ms2ex.GameHandlers.Skill](Ms2ex.GameHandlers.Skill.md)
- [Ms2ex.GameHandlers.SkillBook](Ms2ex.GameHandlers.SkillBook.md)
- [Ms2ex.GameHandlers.SmartPush](Ms2ex.GameHandlers.SmartPush.md): Smart Push: the paid conveniences the client offers mid-activity, such as
extending an instrument performance or keeping a mount from throwing its
rider. Paying grants an additional effect.

- [Ms2ex.GameHandlers.StatPoints](Ms2ex.GameHandlers.StatPoints.md)
- [Ms2ex.GameHandlers.State](Ms2ex.GameHandlers.State.md)
- [Ms2ex.GameHandlers.StateSkill](Ms2ex.GameHandlers.StateSkill.md)
- [Ms2ex.GameHandlers.Taxi](Ms2ex.GameHandlers.Taxi.md)
- [Ms2ex.GameHandlers.Tombstone](Ms2ex.GameHandlers.Tombstone.md)
- [Ms2ex.GameHandlers.Trigger](Ms2ex.GameHandlers.Trigger.md)
- [Ms2ex.GameHandlers.Ugc](Ms2ex.GameHandlers.Ugc.md)
- [Ms2ex.GameHandlers.UseItem](Ms2ex.GameHandlers.UseItem.md)
- [Ms2ex.GameHandlers.UserChat](Ms2ex.GameHandlers.UserChat.md)
- [Ms2ex.GameHandlers.UserEnv](Ms2ex.GameHandlers.UserEnv.md)
- [Ms2ex.GameHandlers.UserSync](Ms2ex.GameHandlers.UserSync.md)
- [Ms2ex.GameHandlers.Vibrate](Ms2ex.GameHandlers.Vibrate.md)
- [Ms2ex.Handlers.ResponseServerEnter](Ms2ex.Handlers.ResponseServerEnter.md)
- [Ms2ex.Handlers.SendLog](Ms2ex.Handlers.SendLog.md)
- [Ms2ex.Helpers.TriggerArgs](Ms2ex.Helpers.TriggerArgs.md): Coercion for trigger-script action and condition arguments. Script
documents arrive with canonical snake_case keys whose values may be
strings or numbers; these helpers normalize them to the types the
runtime works with.

- [Ms2ex.LoginHandlers.CharacterManagement](Ms2ex.LoginHandlers.CharacterManagement.md)
- [Ms2ex.LoginHandlers.ResponseKey](Ms2ex.LoginHandlers.ResponseKey.md)
- [Ms2ex.LoginHandlers.ResponseLogin](Ms2ex.LoginHandlers.ResponseLogin.md)
- [Ms2ex.LoginHandlers.ResponseVersion](Ms2ex.LoginHandlers.ResponseVersion.md)
- [Ms2ex.LoginHandlers.Ugc](Ms2ex.LoginHandlers.Ugc.md)
- [Ms2ex.Managers.Achievement](Ms2ex.Managers.Achievement.md)
- [Ms2ex.Managers.Buff](Ms2ex.Managers.Buff.md)
- [Ms2ex.Managers.Character](Ms2ex.Managers.Character.md)
- [Ms2ex.Managers.Character.Equips](Ms2ex.Managers.Character.Equips.md): Equip transitions owned by the character process.
- [Ms2ex.Managers.Character.Experience](Ms2ex.Managers.Character.Experience.md)
- [Ms2ex.Managers.Character.FallDamage](Ms2ex.Managers.Character.FallDamage.md)
- [Ms2ex.Managers.Character.Pet](Ms2ex.Managers.Character.Pet.md): The character's summoned pet: which item is out, its auto-behaviour
config and its collection bookkeeping. The state rides the character
struct as volatile runtime state (like `field_pid`) — the field process
owns the spawned actor, this module owns the decision to have one.
- [Ms2ex.Managers.Character.Revival](Ms2ex.Managers.Character.Revival.md): Death and revival logic for a character.
- [Ms2ex.Managers.Character.Skill](Ms2ex.Managers.Character.Skill.md)
- [Ms2ex.Managers.Character.SkillCooldown](Ms2ex.Managers.Character.SkillCooldown.md)
- [Ms2ex.Managers.Character.StatPoints](Ms2ex.Managers.Character.StatPoints.md)
- [Ms2ex.Managers.Character.Stats](Ms2ex.Managers.Character.Stats.md)
- [Ms2ex.Managers.CharacterConfig](Ms2ex.Managers.CharacterConfig.md)
- [Ms2ex.Managers.Field](Ms2ex.Managers.Field.md): One field process owns the live state of a single map instance (map +
channel): the players on it, npcs, items, buffs, trigger-script machines
and every other field-object system.
- [Ms2ex.Managers.Field.Banner](Ms2ex.Managers.Field.Banner.md): UGC banners: each map's banners own a set of slots players reserve and
attach artwork to. Slots are either hour-scoped (a fixed hour of the day)
or event-scoped (an explicit start/end time). Slot documents persist
through `Context.BannerSlots`; the field keeps the live copy, activates
slots as their windows open and broadcasts the transitions.

- [Ms2ex.Managers.Field.BattleStance](Ms2ex.Managers.Field.BattleStance.md): The player battle stance (weapon drawn) and its quiet-window expiry. The
client renders a player's weapon in hand only while the player is in the
battle state, which the server signals with the UserBattle packet on every
stance change (see `Packets.UserBattle`).
- [Ms2ex.Managers.Field.Buff](Ms2ex.Managers.Field.Buff.md)
- [Ms2ex.Managers.Field.Character](Ms2ex.Managers.Field.Character.md)
- [Ms2ex.Managers.Field.Instrument](Ms2ex.Managers.Field.Instrument.md)
- [Ms2ex.Managers.Field.InteractObject](Ms2ex.Managers.Field.InteractObject.md): Interact-object lifecycle: objects start Normal, become Reactable on the
first tick, and flip back to Normal when a player interacts. Exhausted
objects (react count reached) hide permanently, unless a hide delay is
configured. Normal objects return to Reactable after their reset time.

- [Ms2ex.Managers.Field.Item](Ms2ex.Managers.Field.Item.md)
- [Ms2ex.Managers.Field.Liftable](Ms2ex.Managers.Field.Liftable.md): Quest liftable props (e.g. the carried squire): rendered by the client
from the field-enter batch, picked up with the interact key (recv
LIFTABLE), and installed at a liftable target box — which fires the
quest's item_move condition.

- [Ms2ex.Managers.Field.Liftup](Ms2ex.Managers.Field.Liftup.md): Liftable object weapons (barrels, crates, pots): the player picks one up
with the interact key, the held object replaces the castable skills with
the throw skill granted by the rolled item, and the throw releases it.
The weapon sits back on its tile after its respawn delay, and a hostile
npc may burst out of the container on lift.

- [Ms2ex.Managers.Field.Npc](Ms2ex.Managers.Field.Npc.md)
- [Ms2ex.Managers.Field.Npc.Battle](Ms2ex.Managers.Field.Npc.Battle.md): Mob aggro and chase: target acquisition, target retention and pathed
movement toward the engaged target.
- [Ms2ex.Managers.Field.Npc.Idle](Ms2ex.Managers.Field.Npc.Idle.md): Mob idle behavior between fights: while out of battle a mob follows its
weighted idle routines — standing, playing a bore emote, or walking to a
random walkable point inside its `move_area` around the spawn point. A
mob without a move area (or without locomotion) stays at its post.
- [Ms2ex.Managers.Field.Npc.Movement](Ms2ex.Managers.Field.Npc.Movement.md): The pathed-walk engine shared by every field walker: mobs chasing a
target, trips home, idle wander legs and summoned pets all advance
along navmesh routes through here.
- [Ms2ex.Managers.Field.Npc.Patrol](Ms2ex.Managers.Field.Npc.Patrol.md): Npc movement along patrol paths: story npcs walk named patrol paths
(script move_npc) and stay at the last waypoint; the movement math also
seeds the scripted-carry follow-dummy that `Managers.Field.Npc` spawns.

- [Ms2ex.Managers.Field.PerformanceStage](Ms2ex.Managers.Field.PerformanceStage.md): The Queenstown concert stage: one player (or their party) holds the stage
at a time, announced to the field as the `music_concert` field property so
clients light up the stage and show the performance timer.
- [Ms2ex.Managers.Field.Pet](Ms2ex.Managers.Field.Pet.md): Summoned pets on the field: the control stream and the follow behavior.
- [Ms2ex.Managers.Field.Portal](Ms2ex.Managers.Field.Portal.md)
- [Ms2ex.Managers.Field.RegionSkill](Ms2ex.Managers.Field.RegionSkill.md)
- [Ms2ex.Managers.Field.Tombstone](Ms2ex.Managers.Field.Tombstone.md)
- [Ms2ex.Managers.Field.Trigger](Ms2ex.Managers.Field.Trigger.md): Trigger-script runtime: every map script runs as an independent state
machine. A machine enters a state (running its on-enter actions), then
each cycle evaluates the state's conditions in document order — the
first that evaluates true runs its inline actions and transitions.
- [Ms2ex.Managers.Field.Trigger.Actions](Ms2ex.Managers.Field.Trigger.Actions.md): Trigger-script action catalog: the server-driven beats a script state
fires — scene/UI, actors, world state, buffs, items and teleports.
Unimplemented actions warn in the log so coverage gaps surface per map.

- [Ms2ex.Managers.Field.Trigger.Conditions](Ms2ex.Managers.Field.Trigger.Conditions.md): Trigger-script condition catalog. A condition evaluates against the
machine's state and the field state; the runtime runs the first
condition that returns true.

- [Ms2ex.Managers.Fishing](Ms2ex.Managers.Fishing.md): The fishing manager owns a character's fishing session — the active rod,
the water tiles it reaches, the fish currently biting — and the fish
album.
- [Ms2ex.Managers.GlobalCounter](Ms2ex.Managers.GlobalCounter.md)
- [Ms2ex.Managers.GroupChat](Ms2ex.Managers.GroupChat.md)
- [Ms2ex.Managers.GuildManager](Ms2ex.Managers.GuildManager.md): Global registry and coordinator for Guild servers and member routing.

- [Ms2ex.Managers.GuildServer](Ms2ex.Managers.GuildServer.md): GenServer that owns the runtime state and member broadcasts of an active guild.

- [Ms2ex.Managers.Inventory](Ms2ex.Managers.Inventory.md)
- [Ms2ex.Managers.Mail](Ms2ex.Managers.Mail.md): Mail flows: sending, collecting attachments and notifications.
- [Ms2ex.Managers.Managed](Ms2ex.Managers.Managed.md)
- [Ms2ex.Managers.Mastery](Ms2ex.Managers.Mastery.md)
- [Ms2ex.Managers.PartyManager](Ms2ex.Managers.PartyManager.md)
- [Ms2ex.Managers.PartySearchServer](Ms2ex.Managers.PartySearchServer.md)
- [Ms2ex.Managers.PartyServer](Ms2ex.Managers.PartyServer.md)
- [Ms2ex.Managers.Quest](Ms2ex.Managers.Quest.md): GenServer to manage quest state for a character.
- [Ms2ex.Managers.Quest.Conditions](Ms2ex.Managers.Quest.Conditions.md): Quest condition helpers.
- [Ms2ex.Managers.Quest.Requirements](Ms2ex.Managers.Quest.Requirements.md): Functions for checking if quest requirements are met.
- [Ms2ex.Managers.Quest.Rewards](Ms2ex.Managers.Quest.Rewards.md): Quest reward helpers.
- [Ms2ex.Managers.Quest.State](Ms2ex.Managers.Quest.State.md): Helper functions for managing quest state.
- [Ms2ex.Managers.Session](Ms2ex.Managers.Session.md)
- [Ms2ex.Managers.SessionManager](Ms2ex.Managers.SessionManager.md)
- [Ms2ex.Managers.Shop](Ms2ex.Managers.Shop.md): Per-character vendor shop state: the open shop window, its instanced stock
for limited-stock shops, and the session's buy-back list.
- [Ms2ex.Managers.SkillCast](Ms2ex.Managers.SkillCast.md)
- [Ms2ex.Managers.Storage](Ms2ex.Managers.Storage.md): Per-account bank storage: the item rows (account-owned `inventory_items`),
the stored mesos and the purchased slot expansion. The process lives only
while the storage window is open — the client's load request starts it and
its close request stops it; every mutation persists immediately.

- [Ms2ex.Managers.Wallet](Ms2ex.Managers.Wallet.md): Per-character wallet state: the character's balances (mesos, valor tokens,
trevas, rues, havi fruits) and a copy of the account balances (merets,
event merets, game merets, meso tokens) it spends.
- [Ms2ex.Navigation](Ms2ex.Navigation.md): Navmesh queries for a map: position validity, floor snapping and
pathfinding. Navmesh coordinates are meters with Y up, so map positions
transform by a -90 degree rotation about X and a 1/100 scale.
- [Ms2ex.NpcDialogue](Ms2ex.NpcDialogue.md): Walks a talk script (npc or quest `script:<id>` document).
- [Ms2ex.Packets](Ms2ex.Packets.md)
- [Ms2ex.Release](Ms2ex.Release.md): Release-time tasks (database creation and migrations) run through
`bin/ms2ex eval` before the application starts.

- [Ms2ex.Repo](Ms2ex.Repo.md)
- [Ms2ex.ScriptConditions](Ms2ex.ScriptConditions.md): Talk-gating conditions of script states (the `conditions` block of a
`script:<id>` document).
- [Ms2ex.Storage](Ms2ex.Storage.md): Lazy, Redis-backed metadata cache.
- [Ms2ex.Storage.Achievements](Ms2ex.Storage.Achievements.md)
- [Ms2ex.Storage.Animations](Ms2ex.Storage.Animations.md)
- [Ms2ex.Storage.Items](Ms2ex.Storage.Items.md)
- [Ms2ex.Storage.Maps](Ms2ex.Storage.Maps.md)
- [Ms2ex.Storage.Npcs](Ms2ex.Storage.Npcs.md)
- [Ms2ex.Storage.Pets](Ms2ex.Storage.Pets.md): `pet:<item id>` documents: the per-pet row — npc appearance, bag slots,
taming ai presets, skill/effects, movement distances, animation timings.
- [Ms2ex.Storage.Quests](Ms2ex.Storage.Quests.md)
- [Ms2ex.Storage.Scripts](Ms2ex.Storage.Scripts.md): NPC / quest talk-script metadata lookups (`script:<id>` documents).
- [Ms2ex.Storage.Skills](Ms2ex.Storage.Skills.md)
- [Ms2ex.Storage.Table.MagicPaths](Ms2ex.Storage.Table.MagicPaths.md)
- [Ms2ex.Storage.Tables.AutoActions](Ms2ex.Storage.Tables.AutoActions.md)
- [Ms2ex.Storage.Tables.Banners](Ms2ex.Storage.Tables.Banners.md)
- [Ms2ex.Storage.Tables.ChatStickers](Ms2ex.Storage.Tables.ChatStickers.md)
- [Ms2ex.Storage.Tables.Constants](Ms2ex.Storage.Tables.Constants.md)
- [Ms2ex.Storage.Tables.ExpTable](Ms2ex.Storage.Tables.ExpTable.md)
- [Ms2ex.Storage.Tables.FieldMission](Ms2ex.Storage.Tables.FieldMission.md)
- [Ms2ex.Storage.Tables.Fish](Ms2ex.Storage.Tables.Fish.md): `fish.xml`: the fish catalogue, the fishing spot of each map and the fish
boxes a spot rolls its catches from.

- [Ms2ex.Storage.Tables.FishingRods](Ms2ex.Storage.Tables.FishingRods.md): `fishingrod.xml`: keyed by the rod code a fishing rod item carries in its
`FishingRod` function parameter.

- [Ms2ex.Storage.Tables.GachaInfo](Ms2ex.Storage.Tables.GachaInfo.md)
- [Ms2ex.Storage.Tables.GlobalDropItemBox](Ms2ex.Storage.Tables.GlobalDropItemBox.md)
- [Ms2ex.Storage.Tables.Guild](Ms2ex.Storage.Tables.Guild.md): `guild.xml`: Guild metadata containing buffs, houses, npcs, and properties.

- [Ms2ex.Storage.Tables.IndividualDropItem](Ms2ex.Storage.Tables.IndividualDropItem.md)
- [Ms2ex.Storage.Tables.Insignias](Ms2ex.Storage.Tables.Insignias.md)
- [Ms2ex.Storage.Tables.InstanceFields](Ms2ex.Storage.Tables.InstanceFields.md): Instance-field table: maps that are instanced rather than shared.
`solo` maps (tutorials, quest instances) allocate a private field per
entry; `channel_scale` maps share one field per channel. Maps absent
from the table are ordinary shared fields.

- [Ms2ex.Storage.Tables.Instruments](Ms2ex.Storage.Tables.Instruments.md)
- [Ms2ex.Storage.Tables.InteractObjects](Ms2ex.Storage.Tables.InteractObjects.md)
- [Ms2ex.Storage.Tables.ItemOptions](Ms2ex.Storage.Tables.ItemOptions.md)
- [Ms2ex.Storage.Tables.Jobs](Ms2ex.Storage.Tables.Jobs.md)
- [Ms2ex.Storage.Tables.LearningQuest](Ms2ex.Storage.Tables.LearningQuest.md)
- [Ms2ex.Storage.Tables.MasteryDifferentialFactors](Ms2ex.Storage.Tables.MasteryDifferentialFactors.md): `masterydifferentialfactor.xml`: how much mastery a harvest still awards
when the recipe sits below the player's grade. Only the number of entries
with a positive factor is used: once the grade difference reaches it, the
harvest awards no mastery at all.

- [Ms2ex.Storage.Tables.MasteryRecipes](Ms2ex.Storage.Tables.MasteryRecipes.md): `masteryreceipe.xml`: one entry per gathering node and craft recipe, keyed
by recipe id (the id an interact object's `item.recipe_id` points at).

- [Ms2ex.Storage.Tables.MasteryRewards](Ms2ex.Storage.Tables.MasteryRewards.md): `mastery.xml`: per mastery type, the mastery value each grade starts at and
the reward box handed out for reaching it.

- [Ms2ex.Storage.Tables.MeretMarket](Ms2ex.Storage.Tables.MeretMarket.md): The premium catalog entries of the meret market and its tab layout.

- [Ms2ex.Storage.Tables.PetExp](Ms2ex.Storage.Tables.PetExp.md): `petexp.xml`: exp required per pet level, keyed by pet rarity
(1 = normal .. 6 = artifact).

- [Ms2ex.Storage.Tables.PremiumClub](Ms2ex.Storage.Tables.PremiumClub.md)
- [Ms2ex.Storage.Tables.Shop](Ms2ex.Storage.Tables.Shop.md): Vendor shop metadata: one entry per shop id, with the restock policy for
limited-stock shops (`enable_reset`).

- [Ms2ex.Storage.Tables.ShopItems](Ms2ex.Storage.Tables.ShopItems.md): Vendor shop stock entries, grouped by shop id and keyed by the shop item
id (`sn`) each entry carries in the shop window packets.

- [Ms2ex.Storage.Tables.SmartPush](Ms2ex.Storage.Tables.SmartPush.md)
- [Ms2ex.Storage.Tables.UgcDesign](Ms2ex.Storage.Tables.UgcDesign.md): Cost and rarity of the design shop templates a player can turn into an item.

- [Ms2ex.Storage.Tables.UserStats](Ms2ex.Storage.Tables.UserStats.md)
- [Ms2ex.Storage.Triggers](Ms2ex.Storage.Triggers.md): Per-map trigger scripts, keyed by the map's xblock name. Each document
holds every script of the xblock: states with on-enter/on-exit actions
plus ordered conditions carrying their transition target.

- [Ms2ex.TransferFlags](Ms2ex.TransferFlags.md)
- [Ms2ex.Workers.DailyReset](Ms2ex.Workers.DailyReset.md): Runs at midnight (Oban crontab) to reset each character's daily meso
instant-revive allowance. The counter is stored on the character row so it
survives restarts; only the day roll-over (this job) clears it. Connected
players are told immediately so their in-memory counter and the client's
"uses left" gauge reset too.

- [Ms2exWeb](Ms2exWeb.md): The entrypoint for defining your web interface, such
as controllers, views, channels and so on.
- [Ms2exWeb.AccountSocket](Ms2exWeb.AccountSocket.md)
- [Ms2exWeb.CacheBodyReader](Ms2exWeb.CacheBodyReader.md): Keeps the raw request body around. The game client posts binary payloads that
the parsers would otherwise consume before a controller can read them.

- [Ms2exWeb.ClientController](Ms2exWeb.ClientController.md): Binary endpoints the game client polls outside of the TCP session. Requests
and responses are raw packets; responses are zlib compressed.

- [Ms2exWeb.Endpoint](Ms2exWeb.Endpoint.md)
- [Ms2exWeb.Helpers.Ugc](Ms2exWeb.Helpers.Ugc.md): Shared plumbing for the user generated content endpoints: reading the binary
upload envelope, storing files inside the data directory and serving them back.
- [Ms2exWeb.Router](Ms2exWeb.Router.md)
- [Ms2exWeb.Telemetry](Ms2exWeb.Telemetry.md)
- [Ms2exWeb.Ugc.BannerController](Ms2exWeb.Ugc.BannerController.md): Artwork displayed on field advertising banners.
- [Ms2exWeb.Ugc.BlueprintController](Ms2exWeb.Ugc.BlueprintController.md): Previews of saved housing layouts.
- [Ms2exWeb.Ugc.GuildController](Ms2exWeb.Ugc.GuildController.md): Guild emblems and the posters hung in guild halls.
- [Ms2exWeb.Ugc.ItemController](Ms2exWeb.Ugc.ItemController.md): Meshes of items designed by players.
- [Ms2exWeb.Ugc.ItemIconController](Ms2exWeb.Ugc.ItemIconController.md): Icons rendered by the client for player designed items.
- [Ms2exWeb.Ugc.ProfileController](Ms2exWeb.Ugc.ProfileController.md): Character profile pictures.
- [Ms2exWeb.Ugc.UploadController](Ms2exWeb.Ugc.UploadController.md): Single entry point the game client posts every kind of user generated content
to. The type in the envelope decides which resource the payload belongs to.

- Schema
  - [Ms2ex.Schema.Account](Ms2ex.Schema.Account.md)
  - [Ms2ex.Schema.AccountStorage](Ms2ex.Schema.AccountStorage.md)
  - [Ms2ex.Schema.AccountWallet](Ms2ex.Schema.AccountWallet.md)
  - [Ms2ex.Schema.Achievement](Ms2ex.Schema.Achievement.md)
  - [Ms2ex.Schema.BannerSlot](Ms2ex.Schema.BannerSlot.md)
  - [Ms2ex.Schema.Character](Ms2ex.Schema.Character.md)
  - [Ms2ex.Schema.CharacterBuff](Ms2ex.Schema.CharacterBuff.md)
  - [Ms2ex.Schema.CharacterConfig](Ms2ex.Schema.CharacterConfig.md)
  - [Ms2ex.Schema.CharacterQuest](Ms2ex.Schema.CharacterQuest.md): Schema for character quests.
  - [Ms2ex.Schema.CharacterShopData](Ms2ex.Schema.CharacterShopData.md)
  - [Ms2ex.Schema.CharacterShopItemData](Ms2ex.Schema.CharacterShopItemData.md)
  - [Ms2ex.Schema.CharacterStats](Ms2ex.Schema.CharacterStats.md)
  - [Ms2ex.Schema.CharacterTitle](Ms2ex.Schema.CharacterTitle.md)
  - [Ms2ex.Schema.ChatStickerGroup](Ms2ex.Schema.ChatStickerGroup.md)
  - [Ms2ex.Schema.Emote](Ms2ex.Schema.Emote.md)
  - [Ms2ex.Schema.FavoriteChatSticker](Ms2ex.Schema.FavoriteChatSticker.md)
  - [Ms2ex.Schema.Friend](Ms2ex.Schema.Friend.md)
  - [Ms2ex.Schema.Guild](Ms2ex.Schema.Guild.md)
  - [Ms2ex.Schema.GuildApplication](Ms2ex.Schema.GuildApplication.md)
  - [Ms2ex.Schema.GuildMember](Ms2ex.Schema.GuildMember.md)
  - [Ms2ex.Schema.HotBar](Ms2ex.Schema.HotBar.md)
  - [Ms2ex.Schema.InventoryTab](Ms2ex.Schema.InventoryTab.md)
  - [Ms2ex.Schema.Item](Ms2ex.Schema.Item.md)
  - [Ms2ex.Schema.Mail](Ms2ex.Schema.Mail.md)
  - [Ms2ex.Schema.PremiumMembership](Ms2ex.Schema.PremiumMembership.md)
  - [Ms2ex.Schema.Skill](Ms2ex.Schema.Skill.md)
  - [Ms2ex.Schema.SkillTab](Ms2ex.Schema.SkillTab.md)
  - [Ms2ex.Schema.UgcResource](Ms2ex.Schema.UgcResource.md)
  - [Ms2ex.Schema.Wallet](Ms2ex.Schema.Wallet.md)

- Enums
  - [Ms2ex.Enums.AchievementRewardType](Ms2ex.Enums.AchievementRewardType.md)
  - [Ms2ex.Enums.ApplyTargetType](Ms2ex.Enums.ApplyTargetType.md)
  - [Ms2ex.Enums.AttackType](Ms2ex.Enums.AttackType.md)
  - [Ms2ex.Enums.BadgeType](Ms2ex.Enums.BadgeType.md)
  - [Ms2ex.Enums.BasicStatType](Ms2ex.Enums.BasicStatType.md)
  - [Ms2ex.Enums.BlueprintType](Ms2ex.Enums.BlueprintType.md)
  - [Ms2ex.Enums.CaughtFishType](Ms2ex.Enums.CaughtFishType.md): Which mastery notice the client shows for a caught fish.
  - [Ms2ex.Enums.CharacterDeleteError](Ms2ex.Enums.CharacterDeleteError.md)
  - [Ms2ex.Enums.ChatType](Ms2ex.Enums.ChatType.md)
  - [Ms2ex.Enums.EquipSlot](Ms2ex.Enums.EquipSlot.md)
  - [Ms2ex.Enums.FieldProperty](Ms2ex.Enums.FieldProperty.md)
  - [Ms2ex.Enums.FishingError](Ms2ex.Enums.FishingError.md): Error codes the client renders for fishing actions.
  - [Ms2ex.Enums.Gender](Ms2ex.Enums.Gender.md)
  - [Ms2ex.Enums.GuideObjectType](Ms2ex.Enums.GuideObjectType.md): Client-side markers a player controls.
  - [Ms2ex.Enums.GuildError](Ms2ex.Enums.GuildError.md)
  - [Ms2ex.Enums.GuildFocus](Ms2ex.Enums.GuildFocus.md)
  - [Ms2ex.Enums.GuildNpcType](Ms2ex.Enums.GuildNpcType.md)
  - [Ms2ex.Enums.IncludeCasterType](Ms2ex.Enums.IncludeCasterType.md)
  - [Ms2ex.Enums.InsigniaType](Ms2ex.Enums.InsigniaType.md)
  - [Ms2ex.Enums.InventoryTab](Ms2ex.Enums.InventoryTab.md)
  - [Ms2ex.Enums.ItemInventoryError](Ms2ex.Enums.ItemInventoryError.md)
  - [Ms2ex.Enums.ItemType](Ms2ex.Enums.ItemType.md)
  - [Ms2ex.Enums.Job](Ms2ex.Enums.Job.md)
  - [Ms2ex.Enums.MailError](Ms2ex.Enums.MailError.md)
  - [Ms2ex.Enums.MailType](Ms2ex.Enums.MailType.md)
  - [Ms2ex.Enums.MasteryError](Ms2ex.Enums.MasteryError.md): Error codes the client renders for mastery (life skill) actions.
  - [Ms2ex.Enums.MasteryType](Ms2ex.Enums.MasteryType.md): Life skill (mastery) types. The order doubles as the wire order of the
mastery block written into the character packet.

  - [Ms2ex.Enums.MeretMarketCurrency](Ms2ex.Enums.MeretMarketCurrency.md): Currency ids of meret-market entries. Not the wallet wire ids — see
`WalletCurrencyType`.

  - [Ms2ex.Enums.MyInfoError](Ms2ex.Enums.MyInfoError.md)
  - [Ms2ex.Enums.PartyNotice](Ms2ex.Enums.PartyNotice.md)
  - [Ms2ex.Enums.PartySearchError](Ms2ex.Enums.PartySearchError.md)
  - [Ms2ex.Enums.PartySearchSort](Ms2ex.Enums.PartySearchSort.md)
  - [Ms2ex.Enums.QuestConditionType](Ms2ex.Enums.QuestConditionType.md): Quest/achievement condition type ids as used in metadata documents.

  - [Ms2ex.Enums.QuestError](Ms2ex.Enums.QuestError.md): Quest error codes sent to the client when quest operations fail.

  - [Ms2ex.Enums.QuestRemoteType](Ms2ex.Enums.QuestRemoteType.md)
  - [Ms2ex.Enums.QuestState](Ms2ex.Enums.QuestState.md): Quest progression states as serialized in quest packets and rows.

  - [Ms2ex.Enums.RegionType](Ms2ex.Enums.RegionType.md)
  - [Ms2ex.Enums.ReputationType](Ms2ex.Enums.ReputationType.md)
  - [Ms2ex.Enums.ResetType](Ms2ex.Enums.ResetType.md)
  - [Ms2ex.Enums.ShopCurrencyType](Ms2ex.Enums.ShopCurrencyType.md): Payment currency ids as they appear in the shop tables (`payment_type`).
Not the wallet wire ids — see `WalletCurrencyType` for those; the shop
manager maps these onto wallet currencies.

  - [Ms2ex.Enums.ShopError](Ms2ex.Enums.ShopError.md)
  - [Ms2ex.Enums.ShopFrameType](Ms2ex.Enums.ShopFrameType.md)
  - [Ms2ex.Enums.ShopItemLabel](Ms2ex.Enums.ShopItemLabel.md)
  - [Ms2ex.Enums.SkillRank](Ms2ex.Enums.SkillRank.md)
  - [Ms2ex.Enums.SmartPushCurrencyType](Ms2ex.Enums.SmartPushCurrencyType.md): Currency ids of smart-push auto-action packages. Not the wallet wire ids —
see `WalletCurrencyType`.

  - [Ms2ex.Enums.SpecialStatType](Ms2ex.Enums.SpecialStatType.md)
  - [Ms2ex.Enums.StorageError](Ms2ex.Enums.StorageError.md)
  - [Ms2ex.Enums.StringCode](Ms2ex.Enums.StringCode.md)
  - [Ms2ex.Enums.SystemMailContent](Ms2ex.Enums.SystemMailContent.md)
  - [Ms2ex.Enums.SystemNotice](Ms2ex.Enums.SystemNotice.md)
  - [Ms2ex.Enums.TransferType](Ms2ex.Enums.TransferType.md)
  - [Ms2ex.Enums.UgcType](Ms2ex.Enums.UgcType.md)
  - [Ms2ex.Enums.WalletCurrencyType](Ms2ex.Enums.WalletCurrencyType.md): Currency ids on the wallet wire: the CurrencyToken packet and the mesos /
merets packets carry these ids for token currencies. Plural atoms mirror
the wallet columns. Shop entries, the meret market and smart-push packages
use their own currency enums (see `ShopCurrencyType`, `MeretMarketCurrency`
and `SmartPushCurrencyType`) — the same currency has a different id in
each of them.

- Types
  - [Ms2ex.Types.AttributePointSource](Ms2ex.Types.AttributePointSource.md)
  - [Ms2ex.Types.Buff](Ms2ex.Types.Buff.md)
  - [Ms2ex.Types.Color](Ms2ex.Types.Color.md)
  - [Ms2ex.Types.Coord](Ms2ex.Types.Coord.md)
  - [Ms2ex.Types.CoordF](Ms2ex.Types.CoordF.md)
  - [Ms2ex.Types.FieldInstrument](Ms2ex.Types.FieldInstrument.md)
  - [Ms2ex.Types.FieldNpc](Ms2ex.Types.FieldNpc.md)
  - [Ms2ex.Types.FieldPet](Ms2ex.Types.FieldPet.md): A summoned pet on the field: the field actor rendering a pet item.
Wild pets (taming targets) carry a taming rank and no owner.

  - [Ms2ex.Types.GuildBuff](Ms2ex.Types.GuildBuff.md)
  - [Ms2ex.Types.GuildInvite](Ms2ex.Types.GuildInvite.md)
  - [Ms2ex.Types.GuildNpc](Ms2ex.Types.GuildNpc.md)
  - [Ms2ex.Types.GuildPoster](Ms2ex.Types.GuildPoster.md)
  - [Ms2ex.Types.GuildRank](Ms2ex.Types.GuildRank.md)
  - [Ms2ex.Types.Hair](Ms2ex.Types.Hair.md)
  - [Ms2ex.Types.HairData](Ms2ex.Types.HairData.md)
  - [Ms2ex.Types.Item](Ms2ex.Types.Item.md): Item metadata helpers.
  - [Ms2ex.Types.ItemColor](Ms2ex.Types.ItemColor.md)
  - [Ms2ex.Types.ItemPet](Ms2ex.Types.ItemPet.md): Per-item pet state: the identity and progression a pet item instance
carries (`item.data.pet`). Items created before pet support (or freshly
looted) read through `get/1` into these defaults.

  - [Ms2ex.Types.ItemStat](Ms2ex.Types.ItemStat.md)
  - [Ms2ex.Types.ItemStats](Ms2ex.Types.ItemStats.md)
  - [Ms2ex.Types.KeyBind](Ms2ex.Types.KeyBind.md)
  - [Ms2ex.Types.Npc](Ms2ex.Types.Npc.md)
  - [Ms2ex.Types.Party](Ms2ex.Types.Party.md)
  - [Ms2ex.Types.PartySearch](Ms2ex.Types.PartySearch.md)
  - [Ms2ex.Types.PetConfig](Ms2ex.Types.PetConfig.md): Per-pet auto-behaviour config the client edits while the pet is summoned:
potion auto-use thresholds and the loot pickup filter. Held on the
character's pet state while summoned and persisted on the pet item's
data (`data.pet_config`); defaults apply for items never configured.

  - [Ms2ex.Types.Quest.Metadata](Ms2ex.Types.Quest.Metadata.md): Structure of quest metadata documents projected into Redis.

  - [Ms2ex.Types.Quest.Metadata.Basic](Ms2ex.Types.Quest.Metadata.Basic.md): Basic quest information.

  - [Ms2ex.Types.Quest.Metadata.ConditionMetadata](Ms2ex.Types.Quest.Metadata.ConditionMetadata.md): Quest condition metadata.

  - [Ms2ex.Types.Quest.Metadata.Dispatch](Ms2ex.Types.Quest.Metadata.Dispatch.md): Quest dispatch configuration.

  - [Ms2ex.Types.Quest.Metadata.GoToNpc](Ms2ex.Types.Quest.Metadata.GoToNpc.md): Go to NPC quest configuration.

  - [Ms2ex.Types.Quest.Metadata.RemoteAccept](Ms2ex.Types.Quest.Metadata.RemoteAccept.md): Remote quest accept configuration.

  - [Ms2ex.Types.Quest.Metadata.RemoteComplete](Ms2ex.Types.Quest.Metadata.RemoteComplete.md): Remote quest completion configuration.

  - [Ms2ex.Types.Quest.Metadata.Require](Ms2ex.Types.Quest.Metadata.Require.md): Quest requirements.

  - [Ms2ex.Types.Quest.Metadata.Reward](Ms2ex.Types.Quest.Metadata.Reward.md): Quest reward information.

  - [Ms2ex.Types.Quest.Metadata.Reward.Item](Ms2ex.Types.Quest.Metadata.Reward.Item.md): Quest item reward.

  - [Ms2ex.Types.Quest.Metadata.SummonPortal](Ms2ex.Types.Quest.Metadata.SummonPortal.md): Portal summoning configuration.

  - [Ms2ex.Types.QuickSlot](Ms2ex.Types.QuickSlot.md)
  - [Ms2ex.Types.SkillCast](Ms2ex.Types.SkillCast.md)
  - [Ms2ex.Types.SkinColor](Ms2ex.Types.SkinColor.md)
  - [Ms2ex.Types.SyncState](Ms2ex.Types.SyncState.md): Schema and functions for managing and synchronizing game state between clients.
Provides functionality to serialize and deserialize sync state to and from packets.

  - [Ms2ex.Types.Tombstone](Ms2ex.Types.Tombstone.md)

- Contexts
  - [Ms2ex.Context.Accounts](Ms2ex.Context.Accounts.md): Context module for account-related operations.
  - [Ms2ex.Context.Achievements](Ms2ex.Context.Achievements.md)
  - [Ms2ex.Context.BannerSlots](Ms2ex.Context.BannerSlots.md)
  - [Ms2ex.Context.Buffs](Ms2ex.Context.Buffs.md): Buffs that outlive the field they were cast in.
  - [Ms2ex.Context.CharacterConfigs](Ms2ex.Context.CharacterConfigs.md): Context module for the per-character client-config row.
  - [Ms2ex.Context.CharacterStats](Ms2ex.Context.CharacterStats.md)
  - [Ms2ex.Context.Characters](Ms2ex.Context.Characters.md)
  - [Ms2ex.Context.ChatStickers](Ms2ex.Context.ChatStickers.md): Context module for managing chat stickers.

  - [Ms2ex.Context.DailyReset](Ms2ex.Context.DailyReset.md): Resets per-character daily state when the midnight worker fires.
  - [Ms2ex.Context.Damage](Ms2ex.Context.Damage.md): Context module for damage calculation operations.
  - [Ms2ex.Context.Dismantle](Ms2ex.Context.Dismantle.md): Handles the item dismantling functionality.
  - [Ms2ex.Context.Drops](Ms2ex.Context.Drops.md): Rolls items from the server drop tables (individual drop boxes and global
drop boxes), shared by mob loot and item boxes.
  - [Ms2ex.Context.Emotes](Ms2ex.Context.Emotes.md): Context module for character emote-related operations.
  - [Ms2ex.Context.Experience](Ms2ex.Context.Experience.md): Context module for character experience-related operations.
  - [Ms2ex.Context.Fishing](Ms2ex.Context.Fishing.md): Pure fishing behaviour: water-tile reachability, fish selection, bite
timers and catch rolls, plus the session-map transitions.
  - [Ms2ex.Context.Friends](Ms2ex.Context.Friends.md): Context module for friend-related operations.
  - [Ms2ex.Context.Guilds](Ms2ex.Context.Guilds.md): Database context for the Guild System.

  - [Ms2ex.Context.HotBars](Ms2ex.Context.HotBars.md): Context module for hot bar persistence.
  - [Ms2ex.Context.Insignias](Ms2ex.Context.Insignias.md): Name tag symbols. Each insignia is gated on a condition the wearer has to
keep meeting, so the symbol is only drawn while the condition holds.

  - [Ms2ex.Context.Inventory](Ms2ex.Context.Inventory.md): Item persistence helpers.
  - [Ms2ex.Context.ItemConstantStats](Ms2ex.Context.ItemConstantStats.md)
  - [Ms2ex.Context.ItemEnchantStats](Ms2ex.Context.ItemEnchantStats.md)
  - [Ms2ex.Context.ItemRandomStats](Ms2ex.Context.ItemRandomStats.md)
  - [Ms2ex.Context.ItemStaticStats](Ms2ex.Context.ItemStaticStats.md)
  - [Ms2ex.Context.ItemStats](Ms2ex.Context.ItemStats.md): Aggregates the stat bonuses granted by equipped items and learned passive
skills, then applies them to a character's stats.
  - [Ms2ex.Context.ItemStatsCalculator](Ms2ex.Context.ItemStatsCalculator.md)
  - [Ms2ex.Context.ItemTransfer](Ms2ex.Context.ItemTransfer.md): Item trade-state semantics: transfer flags and character binding.
  - [Ms2ex.Context.ItemTypes](Ms2ex.Context.ItemTypes.md)
  - [Ms2ex.Context.Items](Ms2ex.Context.Items.md)
  - [Ms2ex.Context.Mails](Ms2ex.Context.Mails.md): Context module for the Mail System: mail rows, attachments and their
read/collected timestamps. Sending and collection flows live in
`Ms2ex.Managers.Mail`.

  - [Ms2ex.Context.MapBlock](Ms2ex.Context.MapBlock.md)
  - [Ms2ex.Context.Mobs](Ms2ex.Context.Mobs.md)
  - [Ms2ex.Context.PremiumMemberships](Ms2ex.Context.PremiumMemberships.md)
  - [Ms2ex.Context.Quests](Ms2ex.Context.Quests.md): Quest persistence helpers.

  - [Ms2ex.Context.Shops](Ms2ex.Context.Shops.md): Persists per-owner vendor shop state: the restock window of limited-stock
shops and the stock-purchase counters of their items. `owner_id` is the
account id or the character id, depending on the shop's restock policy.

  - [Ms2ex.Context.SkillTabs](Ms2ex.Context.SkillTabs.md)
  - [Ms2ex.Context.Skills](Ms2ex.Context.Skills.md)
  - [Ms2ex.Context.StatPoints](Ms2ex.Context.StatPoints.md)
  - [Ms2ex.Context.Storages](Ms2ex.Context.Storages.md): Persists the per-account bank storage: stored mesos and slot expansion
(`Schema.AccountStorage`) and its item rows. Storage items live in
`inventory_items` owned by the account (`character_id` nil, `account_id`
set), so they never collide with character inventory queries.

  - [Ms2ex.Context.Taxi](Ms2ex.Context.Taxi.md)
  - [Ms2ex.Context.Ugc](Ms2ex.Context.Ugc.md): Persistence for user generated content resources and the files uploaded for
them. A resource row is created by the game server when a client announces an
upload; the web server then stores the file and records the path the client
should fetch it back from.

  - [Ms2ex.Context.Utils](Ms2ex.Context.Utils.md): Utility functions.
  - [Ms2ex.Context.Wallets](Ms2ex.Context.Wallets.md): Row persistence for character and account wallets. Balance mutations,
caps and packet pushes live in `Ms2ex.Managers.Wallet`, which owns the
in-memory balances for an online character.

  - [Ms2ex.Context.World](Ms2ex.Context.World.md)
  - [Ms2ex.Context.WorldGraph](Ms2ex.Context.WorldGraph.md)

- Network
  - [Ms2ex.Net.Logger](Ms2ex.Net.Logger.md): Optional raw packet dump to disk for debugging client flows. Set `PACKET_LOG`
to a file path to enable; without it every call is a no-op. When enabled,
every packet is written regardless of the console `skip_packet_logs` filter.

  - [Ms2ex.Net.Router](Ms2ex.Net.Router.md)
  - [Ms2ex.Net.SenderSession](Ms2ex.Net.SenderSession.md)
  - [Ms2ex.Net.Session](Ms2ex.Net.Session.md): TCP client and protocol for ms2

  - [Ms2ex.Net.Utils](Ms2ex.Net.Utils.md)

- Packets
  - [Ms2ex.Packets.Achievement](Ms2ex.Packets.Achievement.md)
  - [Ms2ex.Packets.AddPortal](Ms2ex.Packets.AddPortal.md)
  - [Ms2ex.Packets.BadgeEquip](Ms2ex.Packets.BadgeEquip.md)
  - [Ms2ex.Packets.BannerList](Ms2ex.Packets.BannerList.md)
  - [Ms2ex.Packets.Breakable](Ms2ex.Packets.Breakable.md)
  - [Ms2ex.Packets.Buff](Ms2ex.Packets.Buff.md)
  - [Ms2ex.Packets.CameraInterpolation](Ms2ex.Packets.CameraInterpolation.md)
  - [Ms2ex.Packets.ChangeBackground](Ms2ex.Packets.ChangeBackground.md)
  - [Ms2ex.Packets.CharacterCreate](Ms2ex.Packets.CharacterCreate.md)
  - [Ms2ex.Packets.CharacterInfo](Ms2ex.Packets.CharacterInfo.md)
  - [Ms2ex.Packets.CharacterList](Ms2ex.Packets.CharacterList.md)
  - [Ms2ex.Packets.CharacterMaxCount](Ms2ex.Packets.CharacterMaxCount.md)
  - [Ms2ex.Packets.ChatSticker](Ms2ex.Packets.ChatSticker.md)
  - [Ms2ex.Packets.Cinematic](Ms2ex.Packets.Cinematic.md)
  - [Ms2ex.Packets.ControlNpc](Ms2ex.Packets.ControlNpc.md)
  - [Ms2ex.Packets.DeadUser](Ms2ex.Packets.DeadUser.md)
  - [Ms2ex.Packets.Decoder](Ms2ex.Packets.Decoder.md): Test/debug helper that decodes a built packet into a plain map of field
values, instead of hand-walking hex bytes with `PacketReader`.
  - [Ms2ex.Packets.Dismantle](Ms2ex.Packets.Dismantle.md)
  - [Ms2ex.Packets.DpsStat](Ms2ex.Packets.DpsStat.md)
  - [Ms2ex.Packets.DynamicChannel](Ms2ex.Packets.DynamicChannel.md)
  - [Ms2ex.Packets.Emote](Ms2ex.Packets.Emote.md)
  - [Ms2ex.Packets.EquipItem](Ms2ex.Packets.EquipItem.md)
  - [Ms2ex.Packets.Experience](Ms2ex.Packets.Experience.md)
  - [Ms2ex.Packets.FallDamage](Ms2ex.Packets.FallDamage.md)
  - [Ms2ex.Packets.Field](Ms2ex.Packets.Field.md)
  - [Ms2ex.Packets.FieldAddItem](Ms2ex.Packets.FieldAddItem.md)
  - [Ms2ex.Packets.FieldAddNpc](Ms2ex.Packets.FieldAddNpc.md)
  - [Ms2ex.Packets.FieldAddPet](Ms2ex.Packets.FieldAddPet.md)
  - [Ms2ex.Packets.FieldAddUser](Ms2ex.Packets.FieldAddUser.md)
  - [Ms2ex.Packets.FieldEntrance](Ms2ex.Packets.FieldEntrance.md)
  - [Ms2ex.Packets.FieldPickupItem](Ms2ex.Packets.FieldPickupItem.md)
  - [Ms2ex.Packets.FieldProperty](Ms2ex.Packets.FieldProperty.md)
  - [Ms2ex.Packets.FieldRemoveItem](Ms2ex.Packets.FieldRemoveItem.md)
  - [Ms2ex.Packets.FieldRemoveNpc](Ms2ex.Packets.FieldRemoveNpc.md)
  - [Ms2ex.Packets.FieldRemoveObject](Ms2ex.Packets.FieldRemoveObject.md)
  - [Ms2ex.Packets.FieldRemovePet](Ms2ex.Packets.FieldRemovePet.md)
  - [Ms2ex.Packets.Fishing](Ms2ex.Packets.Fishing.md): Fishing frames: the water tiles a rod can reach, the bite timer, catches
and the fish album.

  - [Ms2ex.Packets.FollowNpc](Ms2ex.Packets.FollowNpc.md)
  - [Ms2ex.Packets.Friend](Ms2ex.Packets.Friend.md)
  - [Ms2ex.Packets.FunctionCube](Ms2ex.Packets.FunctionCube.md)
  - [Ms2ex.Packets.FurnishingInventory](Ms2ex.Packets.FurnishingInventory.md)
  - [Ms2ex.Packets.Game.Quest](Ms2ex.Packets.Game.Quest.md)
  - [Ms2ex.Packets.GameToGame](Ms2ex.Packets.GameToGame.md)
  - [Ms2ex.Packets.GameToLogin](Ms2ex.Packets.GameToLogin.md)
  - [Ms2ex.Packets.GroupChat](Ms2ex.Packets.GroupChat.md)
  - [Ms2ex.Packets.GuideObject](Ms2ex.Packets.GuideObject.md): Guide objects are the client-side markers a player controls: the fishing
bobber, construction cursor and skill guides.

  - [Ms2ex.Packets.GuideRecord](Ms2ex.Packets.GuideRecord.md)
  - [Ms2ex.Packets.Guild](Ms2ex.Packets.Guild.md): Packet serializer for the Guild System (SendOp 0x8C).

  - [Ms2ex.Packets.HomeCommand](Ms2ex.Packets.HomeCommand.md)
  - [Ms2ex.Packets.InGameRank](Ms2ex.Packets.InGameRank.md)
  - [Ms2ex.Packets.Insignia](Ms2ex.Packets.Insignia.md)
  - [Ms2ex.Packets.InteractObject](Ms2ex.Packets.InteractObject.md): Interact-object frames: field objects the client renders and lets players
interact with (weeds, telescopes, gathering nodes, ...).

  - [Ms2ex.Packets.InventoryItem](Ms2ex.Packets.InventoryItem.md)
  - [Ms2ex.Packets.ItemBox](Ms2ex.Packets.ItemBox.md)
  - [Ms2ex.Packets.ItemLock](Ms2ex.Packets.ItemLock.md)
  - [Ms2ex.Packets.ItemScript](Ms2ex.Packets.ItemScript.md)
  - [Ms2ex.Packets.ItemUse](Ms2ex.Packets.ItemUse.md)
  - [Ms2ex.Packets.Job](Ms2ex.Packets.Job.md)
  - [Ms2ex.Packets.KeyTable](Ms2ex.Packets.KeyTable.md)
  - [Ms2ex.Packets.Lapenshard](Ms2ex.Packets.Lapenshard.md)
  - [Ms2ex.Packets.LevelUp](Ms2ex.Packets.LevelUp.md)
  - [Ms2ex.Packets.Liftable](Ms2ex.Packets.Liftable.md)
  - [Ms2ex.Packets.LoadCubes](Ms2ex.Packets.LoadCubes.md)
  - [Ms2ex.Packets.LoadUgcMap](Ms2ex.Packets.LoadUgcMap.md)
  - [Ms2ex.Packets.LocalCamera](Ms2ex.Packets.LocalCamera.md)
  - [Ms2ex.Packets.LoginRequired](Ms2ex.Packets.LoginRequired.md)
  - [Ms2ex.Packets.LoginResult](Ms2ex.Packets.LoginResult.md)
  - [Ms2ex.Packets.LoginToGame](Ms2ex.Packets.LoginToGame.md)
  - [Ms2ex.Packets.Mail](Ms2ex.Packets.Mail.md): Packet serializer for the Mail System (SendOp 0x55).

  - [Ms2ex.Packets.MarketInventory](Ms2ex.Packets.MarketInventory.md)
  - [Ms2ex.Packets.MassiveEvent](Ms2ex.Packets.MassiveEvent.md)
  - [Ms2ex.Packets.Mastery](Ms2ex.Packets.Mastery.md): Life skill (mastery) frames: mastery value updates, grade reward claims,
crafted item results and the error notices the client renders.

  - [Ms2ex.Packets.Mentor](Ms2ex.Packets.Mentor.md)
  - [Ms2ex.Packets.MeretMarket](Ms2ex.Packets.MeretMarket.md): Meret Market packets: catalog pages (`load_items/3`, `featured_premium/3`),
the purchase acknowledgement (`purchase/5`) and the empty answers for the
player-design sections.

  - [Ms2ex.Packets.Merets](Ms2ex.Packets.Merets.md)
  - [Ms2ex.Packets.Mesos](Ms2ex.Packets.Mesos.md)
  - [Ms2ex.Packets.MoveResult](Ms2ex.Packets.MoveResult.md)
  - [Ms2ex.Packets.MyInfo](Ms2ex.Packets.MyInfo.md)
  - [Ms2ex.Packets.Notice](Ms2ex.Packets.Notice.md)
  - [Ms2ex.Packets.NpcTalk](Ms2ex.Packets.NpcTalk.md): NpcTalk packet builders.
  - [Ms2ex.Packets.NpsInfo](Ms2ex.Packets.NpsInfo.md)
  - [Ms2ex.Packets.OneTimeEffect](Ms2ex.Packets.OneTimeEffect.md)
  - [Ms2ex.Packets.Ops.Recv](Ms2ex.Packets.Ops.Recv.md)
  - [Ms2ex.Packets.Ops.Send](Ms2ex.Packets.Ops.Send.md)
  - [Ms2ex.Packets.PacketReader](Ms2ex.Packets.PacketReader.md)
  - [Ms2ex.Packets.PacketWriter](Ms2ex.Packets.PacketWriter.md)
  - [Ms2ex.Packets.Party](Ms2ex.Packets.Party.md)
  - [Ms2ex.Packets.PartySearch](Ms2ex.Packets.PartySearch.md)
  - [Ms2ex.Packets.PetInventory](Ms2ex.Packets.PetInventory.md)
  - [Ms2ex.Packets.PlayInstrument](Ms2ex.Packets.PlayInstrument.md)
  - [Ms2ex.Packets.PlaySystemSound](Ms2ex.Packets.PlaySystemSound.md)
  - [Ms2ex.Packets.PremiumClub](Ms2ex.Packets.PremiumClub.md)
  - [Ms2ex.Packets.Prestige](Ms2ex.Packets.Prestige.md)
  - [Ms2ex.Packets.ProxyGameObj](Ms2ex.Packets.ProxyGameObj.md)
  - [Ms2ex.Packets.RecallUser](Ms2ex.Packets.RecallUser.md)
  - [Ms2ex.Packets.RegionSkill](Ms2ex.Packets.RegionSkill.md)
  - [Ms2ex.Packets.RequestClientSyncTick](Ms2ex.Packets.RequestClientSyncTick.md)
  - [Ms2ex.Packets.RequestFieldEnter](Ms2ex.Packets.RequestFieldEnter.md)
  - [Ms2ex.Packets.RequestKey](Ms2ex.Packets.RequestKey.md)
  - [Ms2ex.Packets.RequestLogin](Ms2ex.Packets.RequestLogin.md)
  - [Ms2ex.Packets.RequestVersion](Ms2ex.Packets.RequestVersion.md)
  - [Ms2ex.Packets.ResponseCube](Ms2ex.Packets.ResponseCube.md)
  - [Ms2ex.Packets.ResponsePet](Ms2ex.Packets.ResponsePet.md)
  - [Ms2ex.Packets.ResponseRide](Ms2ex.Packets.ResponseRide.md)
  - [Ms2ex.Packets.ResponseTimeSync](Ms2ex.Packets.ResponseTimeSync.md)
  - [Ms2ex.Packets.Revival](Ms2ex.Packets.Revival.md)
  - [Ms2ex.Packets.RevivalConfirm](Ms2ex.Packets.RevivalConfirm.md)
  - [Ms2ex.Packets.RevivalCount](Ms2ex.Packets.RevivalCount.md)
  - [Ms2ex.Packets.RideSync](Ms2ex.Packets.RideSync.md)
  - [Ms2ex.Packets.ServerEnter](Ms2ex.Packets.ServerEnter.md)
  - [Ms2ex.Packets.ServerList](Ms2ex.Packets.ServerList.md)
  - [Ms2ex.Packets.SetCraftMode](Ms2ex.Packets.SetCraftMode.md)
  - [Ms2ex.Packets.Shop](Ms2ex.Packets.Shop.md): Vendor shop window packets: opening a shop, its stock, buy results and
the session's buy-back list.

  - [Ms2ex.Packets.SkillBook](Ms2ex.Packets.SkillBook.md)
  - [Ms2ex.Packets.SkillCancel](Ms2ex.Packets.SkillCancel.md)
  - [Ms2ex.Packets.SkillCooldown](Ms2ex.Packets.SkillCooldown.md)
  - [Ms2ex.Packets.SkillDamage](Ms2ex.Packets.SkillDamage.md)
  - [Ms2ex.Packets.SkillMacro](Ms2ex.Packets.SkillMacro.md)
  - [Ms2ex.Packets.SkillPoint](Ms2ex.Packets.SkillPoint.md)
  - [Ms2ex.Packets.SkillSync](Ms2ex.Packets.SkillSync.md)
  - [Ms2ex.Packets.SkillUse](Ms2ex.Packets.SkillUse.md)
  - [Ms2ex.Packets.SmartPush](Ms2ex.Packets.SmartPush.md)
  - [Ms2ex.Packets.Spec](Ms2ex.Packets.Spec.md): Field-layout contract for `Ms2ex.Packets.Decoder`, the test/debug packet
decoder in `dev/support`.
  - [Ms2ex.Packets.StatPoints](Ms2ex.Packets.StatPoints.md)
  - [Ms2ex.Packets.StateSkill](Ms2ex.Packets.StateSkill.md)
  - [Ms2ex.Packets.Stats](Ms2ex.Packets.Stats.md)
  - [Ms2ex.Packets.StorageInventory](Ms2ex.Packets.StorageInventory.md): Bank storage window packets: the item rows of the account storage, its
stored mesos, slot expansion and errors.

  - [Ms2ex.Packets.StoryBook](Ms2ex.Packets.StoryBook.md)
  - [Ms2ex.Packets.SyncNumber](Ms2ex.Packets.SyncNumber.md)
  - [Ms2ex.Packets.SyncPetTamingPoint](Ms2ex.Packets.SyncPetTamingPoint.md): Syncs a wild pet's taming points after a taming hit or decay tick.
  - [Ms2ex.Packets.Taxi](Ms2ex.Packets.Taxi.md)
  - [Ms2ex.Packets.TimeScale](Ms2ex.Packets.TimeScale.md)
  - [Ms2ex.Packets.Tombstone](Ms2ex.Packets.Tombstone.md)
  - [Ms2ex.Packets.Trigger](Ms2ex.Packets.Trigger.md)
  - [Ms2ex.Packets.Ugc](Ms2ex.Packets.Ugc.md)
  - [Ms2ex.Packets.UnequipItem](Ms2ex.Packets.UnequipItem.md)
  - [Ms2ex.Packets.UnknownSync](Ms2ex.Packets.UnknownSync.md)
  - [Ms2ex.Packets.UserBattle](Ms2ex.Packets.UserBattle.md)
  - [Ms2ex.Packets.UserChat](Ms2ex.Packets.UserChat.md)
  - [Ms2ex.Packets.UserEnv](Ms2ex.Packets.UserEnv.md)
  - [Ms2ex.Packets.UserMoveByPortal](Ms2ex.Packets.UserMoveByPortal.md): Scripted portal moves (`move_user`): the player is dropped 25 units
above the target anchor so the client settles onto the ground instead
of clipping into it.

  - [Ms2ex.Packets.UserState](Ms2ex.Packets.UserState.md)
  - [Ms2ex.Packets.UserSync](Ms2ex.Packets.UserSync.md)
  - [Ms2ex.Packets.Vibrate](Ms2ex.Packets.Vibrate.md)
  - [Ms2ex.Packets.Wallet](Ms2ex.Packets.Wallet.md)
  - [Ms2ex.Packets.Wedding](Ms2ex.Packets.Wedding.md)
  - [Ms2ex.Packets.World](Ms2ex.Packets.World.md)
  - [Ms2ex.Packets.WorldMap](Ms2ex.Packets.WorldMap.md)

- Crypto
  - [Ms2ex.Crypto.Cipher](Ms2ex.Crypto.Cipher.md): Core module handling the MapleStory 2 encryption protocol, providing methods for building
cryptographic sequences and managing initialization vectors (IVs).
  - [Ms2ex.Crypto.RecvCipher](Ms2ex.Crypto.RecvCipher.md): Handles decryption of incoming packets in the MapleStory 2 encryption protocol.
  - [Ms2ex.Crypto.SendCipher](Ms2ex.Crypto.SendCipher.md): Handles encryption of outgoing packets in the MapleStory 2 protocol.

## Mix Tasks

- [mix maple.game](Mix.Tasks.Maple.Game.md): Starts the application and its game TCP listeners (login, world login and
channel servers) without serving the Phoenix web endpoint.
- [mix maple.server](Mix.Tasks.Maple.Server.md): Starts the application with both its game TCP listeners (login, world login
and channel servers) and the Phoenix web endpoint.
- [mix maple.ugc.clear](Mix.Tasks.Maple.Ugc.Clear.md): Removes the configured UGC data directory.

