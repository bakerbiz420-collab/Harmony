# Harmony

Review overlapping World of Warcraft addon helpers, choose a provider for each supported feature, and apply your setup with profiles, protection and undo.

[**Download Harmony 0.3.1**](Downloads/Harmony-0.3.1.zip?raw=true)

Extract the ZIP's **Harmony** folder into **Interface/AddOns**. The result should be **Interface/AddOns/Harmony/Harmony.toc**. Restart WoW for a new addon installation. Open the minimap button or type **/harmony**.

Built for **WoW: Forever, interface 16001**. Other clients are unverified. No other addon is required. Settings coordination currently supports **OneForAll** and **Polestar**; missing providers are omitted from new choices. Other installed addons can be inventoried, protected and enabled/disabled on the Addons tab. Harmony does not guess their settings.

When Polestar is present, its guide settings are preserved. Without it, OneForAll may handle the supported questing helpers. Nameplates remain unchanged. No character profiles, account data or dualbox scripts are shipped.

Start with **Scan Now**, review **Features**, then **Apply My Setup → Confirm & Apply**. Login scans do not change settings. A recovery snapshot is saved before applying.

See [full instructions](Harmony/README.md), [adapter scope](Harmony/OVERLAP-REVIEW.md), and [changes](Harmony/CHANGELOG.md).

## Development checks

Install Python and `lupa` (`python -m pip install lupa`), then run `python test_harmony.py` and `python test_harmony_addons.py` from this directory. These are offline checks; real NPC behavior and visual appearance still need in-game verification.
