# Guild system

Status: core membership flows work — create/disband, invites, search,
applications, expel, leave, leadership transfer, rank editing,
notice/emblem/focus updates, member mottos, check-in and donation, guild
mail, guild chat (+ alert variant gated on the rank permission), UGC emblems
and posters, and presence/PubSub wiring across every join/leave path.

## Guild recall (summon scroll)

The guild recall scroll (item 20300054, function `RecallGuild`) is used
directly from the inventory: the client gates the use on being in a guild
with at least one other member, runs the five-second recall cast, and ends
it with `RequestItemUse` for the scroll. The server consumes the scroll and
sends `RecallUser` (send `0x8E`) mode `4` requests — the same modal
accept/decline prompt the party recall uses — to every promptable guild
member: online, alive, in a field, on a different field than the caster.
Replies (`recv 0x5E` mode 4) are matched by request id — guild requests
carry negative ids so a reply routes to the guild manager directly, never
through the party manager — and pull accepting members to the caster's
current map/position/instance. Both sides get the outcome lines and the
map gate from the shared flow (see the party doc's Notices section).

State lives on the guild (`GuildServer`'s `recall` field: request id,
caster id and name, pending targets' session pids; a 25s window). Members
who leave, are expelled, or go offline are pruned from the targets; an
emptied request is cleared outright, and the caster leaving, being
expelled, or going offline cancels the request outright. The request's
type byte is 1 for guild
requests (0 is the party recall's; the client does not branch on it).

## Still missing or stubbed

- guild buffs, personal buffs, buff upgrades (`UseBuff` 0x58,
  `UsePersonalBuff` 0x59, `UpgradeBuff` 0x5A), npc upgrades (`UpgradeNpc`
  0x6F), gifting (`SendGift` 0x6A, `UpdateGiftLog` 0x6D), capacity increase
  (`IncreaseCapacity` 0x40): opcodes are wired and accepted but parse-only —
  no funds/cost deduction, no buff/npc level change, no gift log. Only the
  metadata (`guild.xml` cost/level/duration tables) and default buff seeding
  at creation exist; real behavior needs to be designed
- guild arcade/raids (`StartArcade` 0x60, `EnterArcade` 0x61) and guild
  events (0x70/0x71/0x75): no packet handling, no room/instance model
- guild house: enter/upgrade persist, but the house map has no content
  (depends on the housing cube system)
- `ListApplications`/`ListAppliedGuilds` wire format is the least-trusted
  packet in the system (derived from client crash analysis; no known-good
  layout to compare against)
- guild leveling not verified end-to-end against rank-up thresholds
- search results do not reflect "already applied" state client-side
