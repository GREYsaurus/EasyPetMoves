# Easy Pet Moves

[![Join our Discord](https://img.shields.io/badge/Discord-Join%20our%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/2e2tkJx5k5)
[![Get it on CurseForge](https://img.shields.io/badge/CurseForge-Easy%20Pet%20Moves-F16436?style=for-the-badge&logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/easy-pet-moves)
[![Latest release](https://img.shields.io/github/v/release/GREYsaurus/EasyPetMoves?style=for-the-badge&label=Latest&include_prereleases)](https://github.com/GREYsaurus/EasyPetMoves/releases)

**Join our Discord: [discord.gg/2e2tkJx5k5](https://discord.gg/2e2tkJx5k5)** for bug reports, ideas, help and release notes. It's the Grey's Addons server, shared with BB's Tour Guide, BB's Hit List and Buff-o-Matic. In game: the **Discord** button in the options panel, or `/epm discord`.

A hunter pet-skill coach for **WoW Forever** (interface 16001). When you reach a level or walk into a zone where you can learn a new pet skill (Bite, Claw, Cower, Dash, Furious Howl and the rest), it tells you, says whether your current pet can use it, and walks you to a beast that teaches it.

- **Announcement pop-up**, not chat spam: the skill and rank, what it does, who teaches it, and "Your pet (Wolf) CAN learn Bite R3" or "CANNOT", with the reason.
- **Step-by-step guide** in a small movable panel: stable your pet, pick a beast, go and tame it, learn the skill, teach it to the pet you keep. Steps tick themselves off where the game lets the addon see it; there is always a **Next** button.
- **Its own arrow.** A rotating arrow with distance, a world map pin and a minimap pin. No TomTom, no libraries.
- **Honest data.** Skills, ranks and beasts come from [Petopia Forever](https://www.wow-petopia.com/forever/). Petopia has no coordinates, so none are invented: see [Coordinates](#coordinates).
- Hunters only. On your other characters it stays completely hidden.

## Installation
1. Copy the `EasyPetMoves` folder into `World of Warcraft\_forever_\Interface\AddOns\`.
   The result should be `...\AddOns\EasyPetMoves\EasyPetMoves.toc`.
2. Restart the game, or `/reload`. Enable **Easy Pet Moves** in the AddOns list.
3. Log in on a hunter of level 10 or higher. Open **Beast Training** once (spellbook, General tab) with a pet out, so the addon can read which pet skills you already know.

## How it works
- **When it checks:** on login, when you level up, and when you change zone or subzone.
- **What counts as available:** Petopia lists the *pet* level each rank needs. A pet can't out-level you and you can't tame a beast above your level, so a rank is offered when your level is at least the rank's level and a beast that teaches it is tameable at your level.
- **Only skills you tame for.** Skills every pet gets from a pet trainer (Growl, Great Stamina, Natural Armor, resistances) are left out: there is nothing to find.
- **Only the best rank** of each skill is offered, and never one you already know.
- **The pop-up's buttons:**
  - **Start guide** opens the guide for that skill.
  - **Skip guide, use current pet** appears when your pet can learn it. It goes straight to the last step (teach it with Beast Training).
  - **Remind me later** keeps quiet for 15 minutes, or until you level up.
  - **Dismiss this skill** stops announcing that skill until a higher rank is available (`/epm forget <skill>` undoes it).
- **The skill list** (`/epm list`, the minimap button, or the pop-up's "see the list" link) shows every pet skill. Three tabs: **Learnable** (what you can get now), **All**, and **Ignored** (skills you dismissed or ignored, and zone reminders). Click a skill to see its ranks, the beasts that teach each rank and whether your pet can learn it. Click a beast, then **Start guide** to be taken there. **Ignore** stops a skill being announced at all; **Stop ignoring** undoes it. **Ignore what my pet can't learn** (under the list) ignores every skill your current pet's family can't learn in one go, and **Un-ignore all** on the Ignored tab (click twice) brings everything back.
- **The minimap button:** click for the skill list, right-click for settings, shift-click to show the guide, drag to move it. Hide it in the settings or with `/epm minimap`.
- **What the addon knows about you** comes from three places: the Beast Training window (read every time it opens), the "You have learned a new spell" chat line, and `/epm known <skill> <rank>` if you want to set it by hand.

## Coordinates
Petopia Forever lists each beast's zone and level but not where it stands, and this addon doesn't guess. For each beast the arrow uses, in order:

1. a hand-verified spot in `Data.lua` (`D.coords`); none are shipped yet, see [TODO.md](TODO.md)
2. the place you were standing the last time you targeted that beast (saved automatically, per account)
3. Questie's spawn data, if Questie and QuestieDB are installed (optional, read-only)
4. nothing: the guide names the zone and there is no arrow

The beast list marks beasts with no coordinates with an orange **?**. Stable masters work the same way: the addon remembers each one you open and points you back to it.

`/epm export` shows everything you've recorded as ready-to-paste `Data.lua` lines. Send them in on Discord and they go into the next release.

## Slash commands (`/epm` or `/easypetmoves`)
| Command | Effect |
|---|---|
| `/epm` | help and version |
| `/epm toggle` | turn the addon on or off |
| `/epm list [skill]` | open the skill list (on that skill, if given) |
| `/epm learnable` | pet skills you can learn now, in chat |
| `/epm check` | show the announcement for the best one |
| `/epm start <skill> [rank]` | start a guide, for example `/epm start bite` |
| `/epm guide` | show or hide the guide panel |
| `/epm next`, `back`, `stop` | step through or end the guide |
| `/epm clear` | clear the waypoint and arrow |
| `/epm way <x> <y>` | test waypoint on the current map (0-100) |
| `/epm known <skill> [rank]`, `/epm forget <skill>` | correct what the addon thinks you know |
| `/epm export` | coordinates you've recorded, as `Data.lua` lines |
| `/epm reset` / `/epm reset all` | window positions and reminders / also this character's progress |
| `/epm minimap` | show or hide the minimap button |
| `/epm options` | settings panel (also Options > AddOns > Easy Pet Moves) |
| `/epm debug` | debug messages, plus a three-line state dump |
| `/epm discord` | the Discord invite link, ready to copy |

## Limitations
- **Beta data.** Petopia says much of its Forever data was gathered in the limited beta and is still being corrected. Entries that look wrong are flagged in the guide and listed in [TODO.md](TODO.md).
- **No shipped coordinates** (see above).
- **No position inside instances.** The arrow says "no position here" and waits.
- **English client.** Skill, family and zone names are matched in English. Other languages need the small name tables in `Locales\enUS.lua` filled in.
- The addon can't see which pet skills you know until you open Beast Training once.

## Development
```
pip install lupa
python tests/run_tests.py
python tools/make_todo.py
```
- `tests/smoke.lua` loads every addon file in TOC order against a mocked WoW API and walks through a session: data checks, the announcement, a full taming guide, the arrow maths and every slash command.
- `tools/make_todo.py` rebuilds [TODO.md](TODO.md) from `Data.lua`.
- All data lives in `EasyPetMoves/Data.lua`. Its header explains the format.
- In-game checklist: [docs/TESTING.md](docs/TESTING.md). Releasing: [docs/RELEASING.md](docs/RELEASING.md). Discord setup: [docs/DISCORD.md](docs/DISCORD.md).

## Releasing
Pushing a version tag publishes automatically: `.github/workflows/release.yml` runs the BigWigs packager, which builds the zip (see `.pkgmeta`), uploads it to CurseForge as a WoW Forever file and creates a GitHub release. Tags containing `beta` or `alpha` publish as beta or alpha files.
```
git tag -a v0.1.0-beta1 -m "Version 0.1.0-beta1"
git push origin v0.1.0-beta1
```
Full walkthrough: [docs/RELEASING.md](docs/RELEASING.md).

## Credits
Pet skill data: [Petopia Forever](https://www.wow-petopia.com/forever/). Thank you to everyone who collected it.

## License
MIT. See [LICENSE](LICENSE).
