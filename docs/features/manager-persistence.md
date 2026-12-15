# Manager state persistence

Planned system — the design is settled here, nothing is implemented yet.
Roadmap tracks it as [Open].

## The convention today

Managers write to the database immediately at each mutation. Wallet changes,
inventory moves and consumption, quest progress, and vendor stock counters
all persist inside the mutation that caused them. Nothing aggregates writes
into a later flush, and a server restart loses nothing that a mutation
already covered.

State that is intentionally in-memory only must be justified by game design:

- default-restock vendor counters (the restock window expires within a
  minute, so persisting them buys nothing),
- the currently open shop and its transient ids (re-opened on demand),
- field entities (mob positions and spawns are server-transient).

Any other manager state that survives only in a GenServer is a gap: a
restart destroys it while the effects the player already saw (mesos paid,
items consumed) stay applied.

## Known gap: vendor buy-back

Sold items live only in the shop manager's memory (`buy_back_items`, at
most 12 entries). The inventory row is consumed at sell time, and when the
list is full the oldest entry's row is deleted outright. A restart or crash
after selling destroys the sold items permanently while the mesos stay
credited.

The fix needs no batching: a sell is one insert. Persist each buy-back
entry the moment it is created and delete it the moment it is bought back
or trimmed, so a restart loses nothing. Entry ids then come from the row
and the in-memory counter goes away.

## Planned: trigger-based flush for opted-in managers

Immediate writes stay the default. For future data whose mutation rate is
high (per-second accumulators, counters touched on every hit) or whose loss
window is acceptable, managers opt into deferred persistence through a
behaviour beside `Ms2ex.Managers.Managed`:

```
use Ms2ex.Managers.Persistent,
    triggers: [map_change: :async, logout: :sync, interval: 30_000]
```

- **Contract**: the manager implements `flush_pending(state) :: state` —
  it persists everything it marked dirty and clears the marks. Dirty
  tracking belongs to each manager (a `MapSet` in its state or a plain
  recomputation); the behaviour does not dictate state shape.
- **Triggers**:
  - `logout: :sync` — a `call` in the session-stop path before the manager
    is stopped; guarantees durability at session end.
  - `map_change: :async` — a `cast` from the field-switch path; a natural
    checkpoint tied to a player action.
  - `interval: ms` — `Process.send_after(:flush, ...)` tick inside the
    manager, draining state even while the player never changes maps.
  - Immediate writes at the mutation point remain always allowed and are
    never forbidden by the system.
- **Registry**: `Ms2ex.Managers.Persistence` holds the list of manager
  modules and their triggers; the session-stop and field-switch paths
  iterate it. Wiring in future data is one list entry plus `flush_pending/1`.

## What defers and what never does

| Data | Mode | Reason |
| --- | --- | --- |
| Wallets, item grants and consumption, quest progress | immediate | economy-critical: a crash-loss window is a dupe or item-destruction exploit |
| Vendor buy-back entries | immediate, one insert per sell | loss is permanent item destruction, and the rate is too low for batching to matter |
| Future hot counters and accumulators | deferred (interval + map change) | high mutation rate; loss of the last interval is acceptable |
| Default-restock vendor counters | memory-only | window expires within a minute by design |

## Build order

1. `Ms2ex.Managers.Persistent` behaviour, trigger registry, and the
   session-stop / field-switch hooks.
2. Buy-back durability as the first consumer — immediate per-sell inserts
   through an inventory location rather than the deferred path (see the gap
   above).
3. The deferred path gets its first real consumer when hot data appears.
