# CurseForge listing: Easy Pet Moves

## Fields
- **Name:** Easy Pet Moves
- **Summary** (short, shown in search results):
  Tells hunters when a new pet skill is available, whether their pet can learn it, and guides them to the beast that teaches it. Built for WoW Forever.
- **Primary category:** Class: Hunter
- **License:** MIT License
- **Source:** https://github.com/GREYsaurus/EasyPetMoves
- **Issues:** https://github.com/GREYsaurus/EasyPetMoves/issues
- **Links section** (project settings > Links): add a link named **Discord** with `https://discord.gg/2e2tkJx5k5`
- **Files:** published automatically from GitHub tags (see docs/RELEASING.md), game version WoW Forever 1.60.1

## Description

[![Join our Discord](https://img.shields.io/badge/Discord-Join%20our%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/2e2tkJx5k5)

**Join our Discord: [discord.gg/2e2tkJx5k5](https://discord.gg/2e2tkJx5k5)** for bug reports, ideas, help and release notes. In game: the Discord button in the options panel, or `/epm discord`.

**Never miss a pet skill again.** Easy Pet Moves tells hunters the moment a new pet skill is within reach, and walks you to a beast that teaches it.

Built specifically for **WoW Forever** (pet training with ranks and training points, 18 pet families, the modern addon API).

### How it works
- **It notices for you.** On login, on level-up and when you change zone, it checks for a pet skill rank you don't know yet and can learn now.
- **A small pop-up, not chat spam:** the skill and rank, what it does, and a beast that teaches it, with the ones in your zone first.
- **Can my pet use it?** "Your pet (Wolf) CAN learn Bite R3", or CANNOT and why: wrong family, pet level too low, or it already knows it.
- **Start guide**, **Remind me later** or **Dismiss this skill**. If your pet can learn it, **Skip guide, use current pet**.

### The guide
A small movable panel takes you through it:

1. Stable your current pet
2. Pick a beast from the list (name, level, zone)
3. Go and tame it
4. Fight with it until you learn the skill
5. Teach the skill to the pet you keep

Steps tick themselves off when the addon can see them happen. There's always a Next button.

### The skill list
Every pet skill in one window: what you can learn now, every rank, the beasts that teach each rank, and whether your pet can learn it. Click a beast and **Start guide**. An **Ignored** tab keeps the skills you've skipped. One click ignores every skill your pet can't learn, and **Un-ignore all** brings them all back. Open it from the **minimap button**, `/epm list`, or the pop-up.

### Its own arrow
A rotating arrow with distance, a world map pin and a minimap pin. **No TomTom needed**, no libraries. It clears itself when you arrive.

### About the data
Skills, ranks and beasts come from Petopia Forever (24 skills learned by taming, 108 ranks, 455 beasts; pet-trainer skills like Growl and Great Stamina are left out). Petopia doesn't list coordinates, and this addon doesn't make any up. The arrow uses:

- a spot you've seen the beast at yourself (saved automatically when you target one)
- Questie's spawn data, if you have Questie installed (optional)
- otherwise the guide names the zone, with no arrow

`/epm export` shows the spots you've recorded. Share them on Discord and they ship in the next version.

### Commands
`/epm` for the list. The useful ones: `/epm list` (the skill list), `/epm start bite`, `/epm guide`, `/epm clear`, `/epm options`.

### Notes
- Hunters only. On your other characters it stays completely hidden.
- Open Beast Training once (spellbook, General tab) so the addon can read which pet skills you already know.
- **Want to test new features early?** In the CurseForge app, right-click the addon > Release Type > Beta.
- Petopia's Forever data is still being corrected; anything that looks wrong is flagged in the guide.
- **Discord:** [discord.gg/2e2tkJx5k5](https://discord.gg/2e2tkJx5k5) is the main place for bug reports, ideas, questions and release notes. For a bug, post in #bug-reports with the Easy Pet Moves tag, the skill and beast, and the lines `/epm debug` prints. A comment here or a [GitHub issue](https://github.com/GREYsaurus/EasyPetMoves/issues) works too.
- More from Grey's Addons: [BB's Tour Guide](https://www.curseforge.com/wow/addons/bb-quest), [BB's Hit List](https://www.curseforge.com/wow/addons/bbs-hit-list), [Buff-o-Matic](https://www.curseforge.com/wow/addons/buff-o-matic).
- Open source (MIT): https://github.com/GREYsaurus/EasyPetMoves.
