<div align="center">

# Infinite Durability & Freshness

**English** &nbsp;·&nbsp; [简体中文](README.zh-CN.md)

**Focus on Bohemia, not repair kits and rotting apples.**<br />
A lightweight Quality-of-Life mod for *Kingdom Come: Deliverance II* that keeps Henry's and your horse's gear forever pristine and stops every food and fresh herb from spoiling — while leaving enemy armor wear, grindstones, smithing, and immersion intact.

<p>
  <a href="https://github.com/XinLinYu/kcd2-infinite-durability-freshness/releases/latest">
    <img src="https://img.shields.io/github/v/release/XinLinYu/kcd2-infinite-durability-freshness?style=flat-square&color=b45309&label=Release" alt="Latest Release" />
  </a>
  <img src="https://img.shields.io/badge/Game-Kingdom%20Come%3A%20Deliverance%20II-1f2937?style=flat-square&logo=steam&logoColor=white" alt="Kingdom Come: Deliverance II" />
  <img src="https://img.shields.io/badge/Dependencies-None%20(Plug%20%26%20Play)-15803d?style=flat-square" alt="Zero Dependencies" />
  <img src="https://img.shields.io/badge/In--Game%20Languages-16%20Supported-0f766e?style=flat-square" alt="16 In-Game Languages" />
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-4f46e5?style=flat-square" alt="MIT License" />
  </a>
  <a href="https://github.com/XinLinYu/kcd2-infinite-durability-freshness/stargazers">
    <img src="https://img.shields.io/github/stars/XinLinYu/kcd2-infinite-durability-freshness?style=flat-square&color=d97706&label=Stars" alt="GitHub Stars" />
  </a>
</p>

<p>
  <a href="#quick-install"><strong>Quick Install</strong></a> &nbsp;·&nbsp;
  <a href="#what-it-does">What It Does</a> &nbsp;·&nbsp;
  <a href="#existing-saves">Existing Saves</a> &nbsp;·&nbsp;
  <a href="#compatibility">Compatibility</a> &nbsp;·&nbsp;
  <a href="#optional-console-commands">Optional Commands</a> &nbsp;·&nbsp;
  <a href="#faq">FAQ</a>
</p>

<img src="workshop/preview.jpg" alt="Infinite Durability & Freshness — Pristine armor, sword, and fresh food and herbs in a medieval tavern" width="900" />

</div>

---

## Why Infinite Durability & Freshness?

Fighting bandits, trekking across Bohemia, and brewing potions are the heart of *Kingdom Come: Deliverance II*. Hunting down a blacksmith after every skirmish, losing a chunk of armor condition after getting knocked out, or opening your chest after a long ride to find spoiled meat and wilted herbs? Much less fun.

**Infinite Durability & Freshness** quietly removes that busywork without turning the game into god mode or breaking the systems you still enjoy.

---

## What It Does

- **Forever-Pristine Gear for Henry & Your Horse** — Covers everything you wear or carry: melee weapons, bows, crossbows, firearms, armor, helmets, hoods, shields, clothes, shoes, torches, and horse tack (saddles, caparisons, horseshoes). Also follows you seamlessly when the story puts you in control of another playable character, or when you buy or switch horses.
- **Fair Combat Preserved** — Only your gear and your horse's gear are protected. Enemy armor and shields still degrade normally when you fight them.
- **No Unconsciousness Gear Penalty** — Getting knocked out will no longer shred your equipment condition, while grindstone sharpening, blacksmithing, dirt and blood, bathhouses, and vanilla repair kits all continue to work normally.
- **Zero Spoilage Everywhere** — All 197 perishable foods and fresh herbs across the base game and DLC (179 foods + 18 fresh herbs — raw and cooked meats, smoked goods, cheeses, breads, fruits, vegetables, and newly picked herbs) stay fresh forever in your backpack, on your horse, and inside your shared stash, even across multi-day time skips and region travel.
- **Ready for Future DLC & Modded Gear** — Weapons, armor, and horse equipment added by future game updates or other mods are protected automatically with no manual patching needed.
- **Clean HUD & Zero-Trace Uninstall** — No extra menus or permanent status icons cluttering your screen. You'll only see a brief native confirmation message in the top-right corner when loading a save (localized across 16 game languages). Disable or delete the mod anytime without leaving anything behind in your save file.

---

## Quick Install

No third-party script extenders or extra tools are required — drop it in and play.

1. Download **`infinite_durability_freshness-v1.0.0.zip`** from the [Latest Release](https://github.com/XinLinYu/kcd2-infinite-durability-freshness/releases/latest) page.
2. Unzip it so you have the `infinite_durability_freshness` folder (with `mod.manifest`, `Data/`, and `Localization/` directly inside).
3. Copy that folder into your game's `Mods` folder (create the `Mods` folder if it doesn't exist yet):
   ```text
   <SteamLibrary>\steamapps\common\KingdomComeDeliverance2\Mods\infinite_durability_freshness\
   ```
4. Launch the game and load a save. Once you're in-game, you'll briefly see **"Infinite Durability & Freshness active"** in the top-right corner — you're all set!

> [!TIP]
> **Uninstalling:** Simply delete the `Mods\infinite_durability_freshness` folder. Your save will continue working normally with no leftover effects. If you later subscribe via Steam Workshop, remove the manually installed folder in `Mods\` so the game doesn't load duplicate copies.

---

## Existing Saves

Completely safe to add to a save in progress. This mod stops all **future** wear and spoilage from the moment you install it:

- **Already-damaged gear** — Repair it back to 100% once (at a craftsman or with a repair kit), and it will stay at 100% forever.
- **Partially aged food & herbs** — They freeze at their current freshness and stop decaying. Any new food or fresh herbs you buy, loot, cook, or pick stay at 100%.

---

## Compatibility

Designed to get along quietly with almost any load order:

- **Plays well with other mods** — Fully compatible with carry-weight mods, merchant and economy mods, lighting and graphics mods, custom weapon/armor/clothing mods, and almost all other gameplay mods.
- **Gentle edits only** — For perishable food and herbs, this mod only turns off the decay timer. It never overwrites prices, weights, nourishment, or energy values tweaked by other mods, and it never modifies weapon, armor, potion, or shop tables.
- **Quest-safe** — Verified that no vanilla quest item relies on spoiling over time, so story and side quests progress without interruption.

---

## Optional Console Commands

Most players never need to touch the console — everything works automatically out of the box. If you launch the game with Steam launch option `-devmode`, four lightweight commands are available anytime:

| Command | What It Does |
| :--- | :--- |
| `idf_status` | Check whether protection is active for your character and horse |
| `idf_toggle` | Pause or resume gear durability protection on the fly *(food & herb freshness stays active until the mod is removed)* |
| `idf_reapply` | Refresh gear durability protection on your character and horse |
| `idf_notify` | Turn the save-load confirmation banner on or off |

---

## FAQ

**Does this mod add any menus or HUD icons?**
No. It stays completely invisible during gameplay so your HUD remains clean, showing only a brief native toast when a save finishes loading.

**Will my clothes and armor still get dirty or bloody? Can I still sharpen swords and forge?**
Yes! Mud, blood, bathhouses, grindstone sharpening, blacksmithing, and repair kits all work exactly like the base game.

**What happens when I buy a new horse or switch characters in story sections?**
Protection follows you automatically. Switching horses transfers protection to your new horse and removes it from your old one; story character swaps are handled automatically as well.

**What if a future game update or DLC adds new items?**
Any new weapons, armor, or horse gear from official updates or other mods are protected right away. If a future update adds brand-new perishable food or herbs, check the [Releases](https://github.com/XinLinYu/kcd2-infinite-durability-freshness/releases) page for an updated build (or rebuild locally in one click using the guide below).

---

<details>
<summary><strong>For Modders &amp; Contributors: Project Structure, Building from Source &amp; Steam Workshop</strong></summary>

### Project Structure

```text
infinite_durability_freshness/
├── mod.manifest                                                      # Game & Steam Workshop manifest
├── build_and_deploy.bat                                              # Double-click Windows build & deploy script
├── tools/
│   └── build_mod.ps1                                                 # Zero-dependency PowerShell 7 build & CryPak packer
├── src/
│   ├── Libs/Tables/rpg/buff__infinite_durability_freshness.xml       # Hidden, non-persistent zero-wear buff (PTF)
│   ├── Libs/Tables/rpg/rpg_param__infinite_durability_freshness.xml  # Unconsciousness gear wear override (PTF)
│   ├── Libs/Tables/item/item__infinite_durability_freshness.xml      # Partial-attribute DecayTime=0 table (197 entries)
│   └── Scripts/Mods/infinite_durability_freshness.lua                # Lifecycle hooks, player/horse buff guard & idf_* commands
└── workshop/
    ├── DESCRIPTION_STEAM_BBCODE.txt                                  # Ready-to-paste Steam Workshop BBCode description
    ├── DESCRIPTION_CN_EN.md                                          # Markdown preview of the bilingual description
    └── preview.jpg                                                   # Steam Workshop cover image (< 1 MB)
```

### Build & Deploy Locally

Requires **PowerShell 7 (`pwsh`)** so all `.pak` archives are written in CryPak's required ZIP `Stored` (method `0`, zero extra headers) format:

1. Double-click `build_and_deploy.bat`, or run:
   ```powershell
   pwsh -NoProfile -ExecutionPolicy Bypass -File .\tools\build_mod.ps1 -Deploy
   ```
2. If the game is installed in a different folder, pass `-GameDir`:
   ```powershell
   pwsh -NoProfile -ExecutionPolicy Bypass -File .\tools\build_mod.ps1 -GameDir "D:\Games\KingdomComeDeliverance2" -Deploy
   ```
3. After future game patches or DLC releases, re-running the build automatically re-extracts all perishable `Food` and `Herb` entries from `Data\Tables.pak` and repacks `dist\infinite_durability_freshness\`.

### Steam Workshop Packaging

1. Install the official free **Kingdom Come: Deliverance II Modding Tools** (AppID `2429020`) from Steam Library -> **Tools**.
2. Launch `Tools\SteamWorkshopUploader\SteamWorkshopUploader.exe`.
3. Point the Mod folder to `dist\infinite_durability_freshness`, select `workshop\preview.jpg` as the preview image, and paste the BBCode description from `workshop\DESCRIPTION_STEAM_BBCODE.txt`.

</details>

---

## Feedback & License

Found a bug or spotted a new DLC food item that still spoils? Feel free to open an [Issue](https://github.com/XinLinYu/kcd2-infinite-durability-freshness/issues). If this mod makes your adventures across Bohemia more relaxing, consider giving the repository a Star!

Released under the [MIT License](LICENSE).
