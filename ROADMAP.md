# Broader addon support

Research shortlist — November 27, 2026. These are candidates, not implemented adapters in 0.3.1. Popularity is a prioritization signal, not proof that an addon or version works on WoW: Forever.

| Priority | Addon family | Overlap to investigate | Project page |
| --- | --- | --- | --- |
| 1 | Leatrix Plus | Broad quality-of-life helpers that compete with OneForAll: quest automation, repairs, junk and NPC shortcuts | [CurseForge](https://www.curseforge.com/wow/addons/leatrix-plus) |
| 2 | Scrap and SellJunk | Competing junk-selling helpers; keep lists, custom junk rules and manual selling must be preserved | [Scrap](https://www.curseforge.com/wow/addons/scrap), [SellJunk](https://www.curseforge.com/wow/addons/sell-junk) |
| 3 | AutoTurnIn | Quest acceptance, turn-in and reward behavior alongside broader helpers and quest guides | [CurseForge](https://www.curseforge.com/wow/addons/autoturnin) |
| 4 | Azeroth Pilot Reloaded | Guide-aware automation; preserve routes and guide state, as with Polestar | [CurseForge](https://www.curseforge.com/wow/addons/azeroth-pilot-reloaded) |
| 5 | Dialogue UI and Immersion | Review actual automation overlaps separately from presentation; replacing quest frames alone is not a duplicate helper | [Dialogue UI](https://www.curseforge.com/wow/addons/dialogueui), [Immersion](https://www.curseforge.com/wow/addons/immersion) |

Leatrix Plus (~81.5 million total downloads) and Scrap (~34 million) provide the first high-reach targets in this shortlist; SellJunk (~4.5 million) is a direct selling competitor. Counts were observed on the linked author project pages and will change. This is not an exhaustive popularity ranking.

For each adapter, inspect the author source for the relevant game flavor/version, identify the actual saved settings or public setters, distinguish general helpers from guide/presentation features, and test available/missing/protected provider cases plus review/apply/undo. An unknown schema stays unsupported rather than receiving guessed writes. Merely listing a candidate here does not enable support.
