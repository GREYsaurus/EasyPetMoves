# Releasing Easy Pet Moves

The same pipeline as BB's Hit List and Buff-o-Matic: push a tag, the BigWigs packager builds the zip, uploads it to CurseForge and creates the GitHub release, then a second job posts in Discord.

What I checked in your other repos before writing this:

| Addon | Workflow | CurseForge secret | Notes |
|---|---|---|---|
| BB's Hit List | `release.yml`, packager v2 | `CF_API_KEY` | this repo copies its form |
| Buff-o-Matic | `release.yml`, packager v2 | `CF_API_TOKEN` | works too; its v1.1.5 log says `Game version: 1.60.1` and `Uploading BuffOMatic-v1.1.5-forever.zip (1.60.1 release)` |
| BB's Tour Guide | `curseforge.yml`, custom uploader on `release: published` | `CF_API_KEY` | not the packager; zip built by hand |

So the secret here is **`CF_API_KEY`**. It can hold the same token as the other repos.

## 1. GitHub repository

Layout (already in this folder):

```
EasyPetMoves/                the addon (this folder is what players install)
  EasyPetMoves.toc
  Locales/enUS.lua  Data.lua  Core.lua  Navigation.lua  UI.lua  Options.lua
.github/workflows/release.yml   tag -> package -> CurseForge + GitHub release
.github/workflows/discord.yml   release -> post in #announcements
.github/ISSUE_TEMPLATE/         bug template and the Discord link
.pkgmeta  .gitignore  README.md  CHANGELOG.md  LICENSE  TODO.md
docs/  tests/  tools/  curseforge/
```

Create the repo and push (run in this folder; `gh` is already signed in as GREYsaurus):

```powershell
git init -b main
```
```powershell
git add -A
```
```powershell
git commit -m "Easy Pet Moves 0.1.0-beta1"
```
```powershell
gh repo create GREYsaurus/EasyPetMoves --public --source . --push --description "Hunter pet-skill coach for WoW Forever: tells you when a new pet skill is available and guides you to the beast that teaches it."
```
```powershell
gh repo edit GREYsaurus/EasyPetMoves --add-topic lua,hunter,world-of-warcraft,wow-addon,wow-forever
```

If you'd rather use another repo name, change it in: the `.toc` (`X-Website`), `Core.lua` (`ns.WEBSITE`), `README.md`, `tools/discord_release_post.py` (`REPO`) and this file.

## 2. CurseForge

1. [ ] Go to <https://authors.curseforge.com/> and sign in. **Create Project** > World of Warcraft > Addons.
2. [ ] Fill it in from [curseforge/LISTING.md](../curseforge/LISTING.md): name, summary, categories, license MIT, source and issues links, the description.
3. [ ] Save. The **project ID** is the number in the "About Project" box on the project page (Buff-o-Matic's is 1825190).
4. [ ] Put it in `EasyPetMoves/EasyPetMoves.toc`, replacing the `0`:
   ```
   ## X-Curse-Project-ID: 1234567
   ```
   While it says `0` the packager has no project to upload to, so do this before the first tag.
5. [ ] API token: profile menu (top right) > **API tokens** > Generate token. You can reuse the token the other addons use.
6. [ ] Store it as a GitHub secret. It asks for the token and never shows it:
   ```powershell
   gh secret set CF_API_KEY --repo GREYsaurus/EasyPetMoves
   ```
7. [ ] If the project's URL isn't `curseforge.com/wow/addons/easy-pet-moves`, fix the slug in `README.md`, `.github/ISSUE_TEMPLATE/config.yml`, `tools/discord_release_post.py` (`CURSEFORGE`) and `curseforge/LISTING.md`.

New projects and their first file go through CurseForge moderation before they're public.

## 3. Beta and release tags

The packager reads the release type from the tag name:

| Tag | CurseForge type | GitHub |
|---|---|---|
| `v0.1.0-alpha1` | Alpha | pre-release |
| `v0.1.0-beta1` | **Beta** | pre-release |
| `v0.1.0` | **Release** | release |

Anything with `beta` in it is Beta, anything with `alpha` is Alpha, and only a plain `vX.Y.Z` is Release.

To publish a beta:

```powershell
git tag -a v0.1.0-beta1 -m "Version 0.1.0-beta1" -m "- First beta: announcements, guide and arrow"
```
```powershell
git push origin v0.1.0-beta1
```

The lines after the first `-m` are the "What's new" of the Discord post (for full releases; betas aren't auto-posted).

Watch it: `gh run watch` or the Actions tab. In the log look for `Game version: 1.60.1`, `CurseForge ID: <id> [token set]` and `Uploading ... (1.60.1 beta) ... Success!`.

**How testers get betas in the CurseForge app:** by default the app only installs Release files. A tester has to opt in once: My Addons > right-click Easy Pet Moves > **Release Type** > **Beta** (or set it for all addons in Settings > Addons > Preferred release type). After that every new beta shows up as a normal update. While the project has only beta files, people on the default "Release" setting see no file to install from the app, so tell testers about the setting in the announcement (the Discord draft does). On the website, betas are under the **Files** tab.

## 4. Game version flag

- The packager takes `## Interface: 16001` from the `.toc`, asks CurseForge's API which game version that is, and tags the file with it. Your Buff-o-Matic log shows it resolving to **1.60.1** and naming the zip `-forever.zip`. Check the same two log lines here after the first tag.
- After upload, the file's page on CurseForge shows "Game Versions: 1.60.1" under the WoW Forever flavour. If it looks wrong you can edit a file's game versions by hand on the website (Files > the file > Edit).
- **When Forever patches** (say 1.60.2, interface 16002): bump `## Interface:` in the `.toc`. If the tag fails with a game-version error, CurseForge hasn't added the new version to its list yet. Then either wait a day, or keep the old interface number for one release (the game loads addons marked out of date if "Load out of date AddOns" is ticked), or force the last listed version for one run by changing the packager step to:
  ```yaml
      - uses: BigWigsMods/packager@v2
        with:
          args: -g 1.60.1
  ```
  I haven't had to use `-g` with a Forever version, so treat that last one as untested and remove it once the new version is listed.
- To confirm the number in game at any time: `/dump (select(4, GetBuildInfo()))`. On 2026-12-02 your installed addons and Blizzard's own UI source both say 16001.

## 5. Versions and the changelog

- **Semantic versions**, `MAJOR.MINOR.PATCH`. While it's 0.x: MINOR for features, PATCH for fixes. 1.0.0 when the beta ends.
- **Betas**: `0.1.0-beta1`, `-beta2`, ... `-beta9`. Keep the number to **one digit** (your own rule from BB's Tour Guide: tag lists sort as text, so `beta10` lands under `beta2`). After `-beta9`, raise the middle number: `0.2.0-beta1`.
- **The `.toc` version is filled in by the packager** (`@project-version@` becomes the tag without the `v`), so there's nothing to bump by hand. An unpackaged copy shows "dev".
- **CHANGELOG.md**: newest first, one `## <version> (<date>)` section, plain bullets written for players. `.pkgmeta` sends this file to CurseForge and the GitHub release as the changelog. Before tagging: rename the top section from "(unreleased)" to the date, commit, then tag.
- **Tag message** = first line `Version X.Y.Z`, then one `-m` per bullet. That's what the Discord post quotes; if you leave them out it quotes the newest CHANGELOG section.

Release checklist:

- [ ] `python tests/run_tests.py` passes
- [ ] `python tools/make_todo.py` if Data.lua changed
- [ ] CHANGELOG.md section dated
- [ ] commit, `git tag -a vX.Y.Z ...`, `git push origin main vX.Y.Z`
- [ ] Actions run is green; CurseForge shows the file with the right type and 1.60.1
- [ ] (full releases) click **Publish** on the #announcements post
