# Harmony 0.3.1

Harmony helps you review overlapping World of Warcraft addon helpers, choose who
handles each supported feature, and apply a setup with a recovery snapshot.
No other addon is required. Choices reflect the providers currently available on
your character; profiles and preferences are created locally, not bundled.

## Install

Download **Harmony-0.3.1.zip** from the repository's Downloads folder. Extract the
`Harmony` folder into your game's `Interface/AddOns` directory. The final path
must be `Interface/AddOns/Harmony/Harmony.toc`. Restart the game if installing a
new addon while it is running, then enable Harmony in the AddOns list.

Built for WoW: Forever (interface 16001). Other WoW clients have not been verified;
changing the interface number alone does not establish API compatibility.

Click the Harmony minimap emblem, or type `/harmony`. Drag the emblem around the
minimap to reposition it. The original teal/violet linked-ring H emblem is included
as a native 128x128 TGA texture; it also appears in the main window and addon list.

## A clear path to finishing

1. **Overview:** press **Scan Now** to inspect supported conflicts. Scanning never
   changes another addon. **Use Suggested Setup** fills in a draft on Features.
2. **Features:** select each provider. **Keep** leaves the current feature alone.
   **Off** disables supported helpers for the feature where offered. With Polestar
   available, guide-related categories offer Polestar or Keep and preserve its
   existing switches. Without Polestar, those categories also offer Off and
   OneForAll if available. Missing providers are never offered as new choices.
3. Press the large green **Apply My Setup** button, available on every tab.
4. Read the review (profile, sharing, feature choices and exact before/after settings),
   then press **Confirm & Apply**. A success message tells you when to reload.

Working choices survive tab switches and closing/reopening the window. Unsaved
assignments are marked; Discard Unsaved Changes restores the selected profile's draft.
Profile switching/copying is blocked while assignment changes are unsaved.

## Profiles & Settings

New characters start with a character-realm named profile. Existing saved profiles
are preserved during upgrades. **Create New Profile** creates an empty independent
profile using the name field. **Use Existing Profile** shares an account profile;
future edits saved to that profile are shared by characters assigned to it.
**Copy Existing Profile** copies its feature assignments to a new independent name.
The picker lists known characters using each profile; a character is registered when
it logs in with Harmony 0.2.0. Profiles are account-wide; character selection and scan
preferences are character-specific. Choosing a profile does not apply its settings.

**Scan at login** and **Show Harmony when a login scan finds conflicts** default on.
Both can be turned off. Alerts appear only for duplicate supported helpers, guide
ownership conflicts, or differences/unavailable providers in the selected profile.
Alerts wait until combat ends. Manual Scan Now works regardless of login preferences.
All login scanning is read-only, including for older profiles previously marked
managed. Version 0.2.0 replaces the old automatic login reconciliation.

## Recovery and scope

Restore Previous Setup in Profiles & Settings restores the last Harmony transaction
on this character. Up to ten snapshots preserve only affected settings, including
previously unset values. Applying rejects a stale review and rolls back on setter
failure. No third-party source code is patched. Reload after apply/restore so
OneForAll's private option visuals and listeners refresh.

Settings adapters reviewed against OneForAll 6.3.0 and Polestar 0.4.3.1, six categories: quests,
turn-ins, repairs, junk selling, flight-map opening and NPC dialogue. Suggestions give
repairs/junk to OneForAll when available, otherwise Polestar, otherwise Keep.
With Polestar available, guide categories remove competing OneForAll automation
without changing any Polestar switches. Without it, OneForAll can handle all six
categories. Nameplate settings and all other settings
remain untouched. The inventory lists all installed addons, but unsupported addons
are never modified. See OVERLAP-REVIEW.md for distinctions and owning source files.
Keep/junk lists, guild repair preferences, gear choices, guide routes and bindings
are preserved. Different clients have separate in-memory settings; account saved
variables follow the game's ordinary last-logout behavior. Profiles become available
on another client after the source client saves them and that client reloads/logs in;
Harmony does not synchronize running clients. Scan/apply on each client as needed.

Validation: shipped core and UI smoke tests cover profiles, account sharing/copy,
character defaults and migration, stale review, combat guards, rollback, nil restore,
read-only login alerts/settings, minimap launcher, tab draft retention, and the
Apply My Setup -> Confirm & Apply flow. Live UI appearance and real NPC behavior
still require in-game verification after reload.


## Addons tab (0.3.0)

The searchable list shows main addon families, collapsed by default. Expand a family
for its module names and Enabled/Disabled, Loaded/On demand status. Grouping uses an
explicit X-Part-Of declaration or a shared name prefix **and** verified required
 dependencies (including nested dependencies). Optional dependencies alone never
merge addons. For this installation Polestar includes its guides, language packs,
options and navigation; Outplayed includes its class modules. Uncertain relationships
remain separate. Built-in Blizzard addons are not exposed as toggleable families.

**Protect settings** saves a family-wide protection flag in the selected Harmony
profile. Polestar and Outplayed default protected. Profile copies include independent
protection flags. Protection blocks Harmony's writes, including Restore; unprotect a
provider before restoring a snapshot affecting it. Review lists protected differences
as skipped; they can still be reported by the scan. Protection does not stop changes
made through the addon itself. Unsupported addons can be protected now and remain
inventoried only until Harmony gains a verified adapter for them. Polestar guide
switches and Outplayed nameplates remain outside consolidation even if family
protection is unchecked. These addons are optional; missing addons do not block
inventory, profiles, or managing the addons you actually have.

**Enabled** stages loading changes for the current character. It does not delete
settings and is independent of settings protection. Choose **Review Addon Changes**,
then **Apply Addon Changes**, then **Reload Now**. No enable/disable or reload occurs
just by opening the tab. The review includes any required external dependencies.
Disabling a required dependency is blocked while an unrelated enabled addon needs it;
stage that dependent off first if desired. Missing dependencies fail before applying.
A failed apply rolls back previous enable states. Re-enabling a disabled family
restores its last module selection; without a prior Harmony snapshot, the game’s
module default enable choices are used. Rechecking an unapplied disable cancels it.
**Discard Addon Changes** cancels staged loading changes. Reload refuses to discard
pending addon changes or unsaved feature choices. Disabling Harmony itself removes
its UI after reload; the game's AddOns screen can enable it again.

API signatures were checked against the installed Polestar source and the client API
schema: https://raw.githubusercontent.com/Gethe/wow-ui-source/live/Interface/AddOns/Blizzard_APIDocumentationGenerated/AddOnsDocumentation.lua

Text is one font point larger throughout Harmony, including labels, buttons, inputs
and review text. Other addons' fonts and HUD settings are not changed.
