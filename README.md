<p align="center"><img src="docs/logo.png" alt="Perpetuity" width="420"></p>

# Perpetuity for PengVIn (Linux)

Perpetuity turns Story Mode into a running gang war: survivors remember you, rivals rise through the ranks, 38 bases change hands, and John Dog has 50 contracts for you.

**Perpetuity is made by [wShimp](https://github.com/wShimp/Perpetuity).** This is a port of version 0.7.5 Alpha, which its author calls experimental, to PengVIn. The campaign scripts are the original ones with the few changes listed below; the Windows plugin and installer are replaced by a small native Linux library.

Logo, story, scripts and design are wShimp's. Playing on Windows? Get the original from [wShimp/Perpetuity](https://github.com/wShimp/Perpetuity).

> **This mod is designed to work on a NON-OFFICIAL port of GTA VI on PC.**
> It is an alpha and may be unstable or not work properly. Back up your saves.
>
> This mod contains:
>
> - No files belonging to Rockstar Games
> - No port or files required for a port
> - No bypassing of anti-piracy protections

## Install

**With one click:** in PengVIn open **Mods → Browse → Sources**, paste `github.com/SilentProvider244/perpetuity-pengvin`, press **Add**, then **Install** the mod. PengVIn gets VISE too if it is missing. For all our mods at once use `github.com/SilentProvider244/pengvin-mods` instead (one of the two links is enough). If you already have Perpetuity by hand or from PengVIn's own list, remove that one first.

**By hand:**

1. Download the zip from the [releases](https://github.com/SilentProvider244/perpetuity-pengvin/releases).
2. Extract the `perpetuity` folder into PengVIn's `mods` folder (`~/.local/share/PengVIn/mods`).
3. Enable **VISE** and **Perpetuity** in the launcher.

## Requirements

- PengVIn with mod ABI 1.6 or later
- The **VISE** mod, enabled

A long campaign needs more script storage and memory than VISE gives by default (64 KiB and 16 MiB). The mod takes care of it: if VISE's settings file `mods/.pengvin/data/vise/vise.ini` has no values for them, the mod adds them at the first start and changes nothing else there. They count from the next start of the game on. Values you set yourself stay; they should be:

      [luau]
      max_storage_bytes = 1048576
      max_memory_bytes = 33554432

## How to use

- Load a Story Mode save and walk around for a few seconds.
- Press **F1**, or hold **R3** and tap **D-pad Down**. (The Windows version uses F3, which is PengVIn's FPS display.) Another key can be picked in the mod under Options.
- Each save has its own campaign, and it follows your playthrough: when the game writes another save file (autosave, a save made by hand), the campaign is kept there too. Back up your saves first; this is an alpha.
- The new menu is a graffiti wall: move with mouse, W A S D or the left stick, open with Enter or A. **0** on the keyboard, or **Y** (**Triangle**), switches to the classic menu and back. The original uses Tab and LB + RB, which VIronMan needs for its weapon wheel and flight.
- **Options > Compatibility** checks VISE, the campaign storage, the controller and payments, and shows how full the storage is.
- **Options > Campaign saving** can share one campaign between saves. A shared campaign stays where you put it and does not follow a new save file.
- The original player guide is [here](upstream/GUIDE.md).

## Settings

**Language** switches menus, messages, news and letters to English, Deutsch, Français, Español or Português (Brasil). It is also in Perpetuity's own menu under **Options > Language**. It applies at once and leaves your campaign alone. English, Français and Español are the author's texts, Deutsch and Português (Brasil) belong to this port.

**Pay earnings into BuckMe** pays what you earn into the character's bank account. Turn it off to keep the money inside the campaign.

**Hide the base panel after 8 seconds** keeps the panel at a hostile base from staying on screen. It comes back when something changes.

**Gang wars and raids** and **Street encounters** set how often they come: **Rare** (half as often), **Normal** (as in the original) or **Often** (twice as many gang wars, four times as many street encounters). A gang war can hit any gang, so not each one is a raid on you.

**Street encounters near gang territory only** keeps the random encounters (white question marks) within about 500 m of a site held by a rival gang, and they belong to that gang. Contracts and funerals are not affected. It is off by default: the original lets them appear anywhere.

**Raid timer** puts one line at the top of the screen: the countdown to the next gang war, or where one is announced or under way. It is off by default.

In the menu itself, **Options > Gameplay** has the original's switches for this campaign: **Contracts only**, or gang wars, raids on your crew, takeovers, street encounters and more one by one.

**Options > Operation icons** has a third choice: **Nearby or tracked** keeps every icon more than about 150 m away off the minimap, unless you track it or set a waypoint on it. Attacks on your own bases always stay. The pause map keeps them all. The circles around a search area and a war zone are then only drawn on the pause map, and only when you are within 150 m of their edge: the game also shows them as a pink dot in the world, however far away they are.

## Changes from the original

- Campaigns stay in VISE's own script storage, as before. The original moved to an SQLite database in 0.7.0, which needs its Windows plugin. Existing campaigns therefore load as they are, and when the storage runs full the oldest history gives way to new entries, as the original does without its plugin. Long histories are shorter than on Windows.
- The original tells copies of a save apart by a tag that VISE writes into it. This port does not write into your saves; it uses the slot, as described above.
- The loaded save slot comes from PengVIn's saves API instead of VISE's log file.
- Payments use VISE's own bank functions; the separate Windows payment plugin is not needed.
- Controllers are read by PengVIn; the Windows DualSense fallback is not needed.
- F1 instead of F3 as the default key, 0 and Y switch the menu layout instead of Tab and LB + RB.
- **Options > Language** also has German and Portuguese. The update check belongs to the Windows plugin and is off: updates come through PengVIn's mod list.
- The mouse on the graffiti wall is read through PengVIn.
- The number of defenders left also includes fighters who hold no named place in the campaign. The takeover odds are unchanged.
- If only the game's own workers are found at a base for 45 seconds, one of them leads it. Otherwise such a base has no leader and cannot be taken.
- A fight for a base that is past its deadline and sees no casualty for 60 seconds is settled: the attackers take the base if none of its defenders is left standing, otherwise it is held.
- VISE's new people arrive hidden and marked as mission entities. Crew members among them are accepted, so the crew you send to a raid arrives; a visible mission entity is still refused.
- The game books a BuckMe payment a moment after accepting it. The mod waits up to 15 seconds for the balance to change before it puts a payment on hold for review. Payouts stop when BuckMe is full, not at a fixed $2,000,000.

## What has been tested

127 of the original's 135 passing tests pass unchanged with F1 as the menu key. The other eight expect the F3 key, Tab as the layout key, the Windows update check, save tags, three languages or a later registration of the population filter. Campaigns from 0.6.1 load with their bases, people and money. Please report problems with this port [here](https://github.com/SilentProvider244/perpetuity-pengvin/issues), not to wShimp.

## Build

    ./build.sh

The finished mod is in `dist/perpetuity`. `scripts/` and `licenses/` are written by `build.sh` too: with them in place, `cargo build --release --locked` is enough. `upstream/` holds the original scripts unchanged; `build.sh` lists every change made to them.

## License

- Translations (German, French, Spanish, Brazilian Portuguese): SilentProvider244. They are part of this port, not of the original
- Campaign scripts, sounds and logo: Copyright (c) 2026 wShimp and Perpetuity contributors, [MIT](upstream/LICENSE)
- Linux library (`src`, `port`, `crates`): [GPL-3.0-or-later](LICENSE), because it links PengVIn's mod SDK and the VISE bridge
- Fonts, VISE and others: [notices](upstream/NOTICES.txt)

Not affiliated with Rockstar Games or Take-Two Interactive.
