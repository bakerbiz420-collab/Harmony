# Installed addon overlap review — November 27, 2026

This review documents adapter behavior when both providers are available. Neither
provider is required. Since 0.3.1, installations without Polestar may assign the
guide-related helper categories to OneForAll, Off, or Keep. With Polestar available,
the guide protection policy below remains in effect. Other addons are inventoried
and can be protected or enabled/disabled; their feature settings are not inferred.

Reviewed installed OneForAll 6.3.0 `QoL.lua`, Polestar 0.4.3.1 `Core/Automation.lua`,
`QoL/QoL.lua`, `QoL/Gossip.lua`, `QoL/Vendor.lua`, and OutplayedCombat's loaded modules
and source. The installed addon inventory is also available from Harmony.

| Area | Finding | Harmony policy |
| --- | --- | --- |
| Accept / turn in quests | OneForAll general automation duplicates Polestar's guide-aware automation. | Polestar owns it. Disable competing OneForAll switches, preserve Polestar's current values. |
| NPC dialogue | OneForAll service shortcuts overlap Polestar single-option shortcuts and guide-directed vendor/trainer dialogue. | Polestar owns it. Preserve both guide and single-option switches; disable OneForAll service shortcuts only after review/apply. |
| Flight map | Both can open the flight map. Polestar also provides separate guide-flight selection. | Preserve Polestar. Disable OneForAll's map-opening helper; do not touch flightAutoTake. |
| Repair / junk selling | Both providers automate these. Separate keep/junk lists have different contents. | Suggest OneForAll; allow explicit Polestar, Off or Keep. Never merge or discard item lists. Guild repair preference unchanged. |
| Guide routes / steps / navigation | Polestar's guide engine is distinct from generic QoL. | Not writable by Harmony. Routes, step progress, guide-specific targeting/items, buys, restocking, hearth binding and guide-flight decisions are preserved. |
| Quest rewards / gear offers | Polestar reward handling and gear offers coexist with OneForAll reward-value information and BetterX gear evaluation. These are not equivalent settings. | Preserve existing behavior; no adapter merges them or auto-selects/equips rewards. |
| Nameplates / quest markers | OutplayedCombat has a full nameplate subsystem. Other addons can add quest-related marks; those are not replacement nameplate engines. | Outplayed's settings are never written. Preserve guide marks and existing overlays rather than guessing which to disable. |
| Outplayed vendor / quest automation | No AcceptQuest, GetQuestReward, RepairAllItems, or matching vendor/quest automation switches found in the inspected OutplayedCombat source. | No vendor/quest adapter needed for Outplayed. |

Harmony is an allowlist-based coordinator, not a general settings resetter. Protected
guide categories allow only **Polestar** or **Keep**; Polestar's own guide settings stay
unchanged even when its category is selected. Existing profiles requesting another
provider for these categories are rejected and must be reviewed again. Other addons,
including combat, fishing, auction, HUD and display addons, remain inventoried only.

No changes to any provider settings occur just by installing or opening Harmony.
Use Suggest assignments, Review changes, and Apply reviewed plan to remove duplicates.
