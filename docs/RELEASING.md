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

The repo exists: <https://github.com/GREYsaurus/EasyPetMoves> (public, `main`, topics set, website field = the Discord invite).

## 2. CurseForge: what's done, and the two things only you can do

Done on 2026-12-02:

- [x] Project created: **Easy Pet Moves**, ID **1847874**, <https://www.curseforge.com/wow/addons/easy-pet-moves> (not public until a moderator approves it).
- [x] Name, summary, logo ([curseforge/logo-512.png](../curseforge/logo-512.png)), category Class > Hunter, comments on, Discord social link, MIT license, third-party distribution allowed, description from [curseforge/LISTING.md](../curseforge/LISTING.md).
- [x] Source tab: GitHub `GREYsaurus/EasyPetMoves`, "No automatic packaging" (GitHub Actions uploads the files, CurseForge doesn't pull them).
- [x] `## X-Curse-Project-ID: 1847874` is in `EasyPetMoves/EasyPetMoves.toc`. That line is how the packager knows which project to upload to.

**Still to do, by you. These link GitHub to CurseForge:**

1. [ ] **Give the repo your CurseForge API token.** The packager uploads with it; without it the GitHub release is still made but nothing reaches CurseForge.
   - Token: <https://authors.curseforge.com/> > profile picture (top right) > **API tokens**. Use the one your other addons use, or **Generate token** (name it anything, e.g. `github-actions`). Copy it.
   - Store it as a repository secret named exactly `CF_API_KEY`. This asks for the token and never shows it:
     ```powershell
     gh secret set CF_API_KEY --repo GREYsaurus/EasyPetMoves
     ```
     Or on the website: repo > Settings > Secrets and variables > Actions > **New repository secret**, name `CF_API_KEY`.
   - Check it's there (shows the name and date only):
     ```powershell
     gh secret list --repo GREYsaurus/EasyPetMoves
     ```
   Nothing else is needed for GitHub's side: `GITHUB_OAUTH` in the workflow is the token GitHub Actions provides by itself.
2. [ ] **Push the first tag** (section 3). A CurseForge project with no file isn't reviewed; the first upload puts the project and the file in the moderation queue together. Approval usually takes from a few hours to a couple of days, and you get an email and a notification on authors.curseforge.com.

Optional, on the project's pages at <https://authors.curseforge.com/#/projects/1847874/general>:

- [ ] Additional categories (General tab): Companions, Map & Minimap.
- [ ] Screenshots (Media tab) once you have some from the game. Listings with images do better.
- [ ] A nicer logo if you want one; the current one is a placeholder I drew.

If the first run fails at the CurseForge step, the log line tells you which link is broken:

| Log says | Meaning | Fix |
|---|---|---|
| `Skipping upload to CurseForge... Missing CF_API_KEY` | secret not set, or misspelled | step 1 |
| `CurseForge ID: 1847874 [token set]` then `401` / `403` | token wrong, revoked, or from another account | new token, step 1 again |
| `Error fetching game version info` / no matching game version | CurseForge doesn't list the interface number yet | section 4 |

You don't need a new commit to retry: Actions > the failed run > **Re-run all jobs**.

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
