# Easy Pet Moves on the Grey's Addons Discord

Adding a fourth addon. Same routine as BB's Hit List and Buff-o-Matic: one new role, one new tag in each forum, and refreshed texts that now name all four addons. No new channels. About 20 minutes.

## What I found in your earlier sessions

Read from the BB's Tour Guide, BB's Hit List and Buff-o-Matic sessions and their folders (the two `discord-guide.html` checklists, the READMEs, workflows, `curseforge/LISTING.md`, `Discord.lua`).

| Thing | What you have |
|---|---|
| Server | **Grey's Addons**, one server shared by all addons |
| Invite | `https://discord.gg/2e2tkJx5k5` in every current README, CurseForge listing and `Discord.lua` |
| Channels | `#rules`, `#announcements` (followable; you click Publish), three forums `#bug-reports`, `#suggestions`, `#help`, and `#github` (repo feed) |
| Per-addon structure | No category or channel per addon. Each forum has a **required addon tag** (🧭 BB's Tour Guide, 🎯 BB's Hit List, 🛡️ Buff-o-Matic) plus status tags (Open, Confirmed, Fixed, Needs Info) |
| Roles | One per addon, no permissions, not mentionable by members, only there for release pings. Handed out by the onboarding question "Which addons do you use?" |
| Pinned post | One "How to report a bug" post in `#bug-reports`, with a section per addon (a forum pins only one post) |
| Release automation | No bot. A webhook on `#announcements` per addon: repo secret `DISCORD_ANNOUNCE_WEBHOOK`, repo variables `DISCORD_ROLE_ID` and optional `DISCORD_BUGS_CHANNEL_ID`; `discord.yml` + `tools/discord_release_post.py` build the post. Pre-releases are skipped |
| GitHub feed | One webhook on `#github`, added to each repo with `/github` on the end, events Issues and Releases |
| README wording | Discord badge first, then "**Join our Discord: [discord.gg/…](…)** for bug reports, ideas, help and release notes." plus where the in-game button is |
| CurseForge wording | Same badge and line at the top of the description, and a "**Discord:** … is the main place for…" bullet under Notes |
| In game | A Discord button, `/<cmd> discord`, and a one-time pop-up (Buff-o-Matic skips it when BB's Tour Guide is loaded) |

**Not found, or different from what you asked for. Please correct me:**

- **An older invite, `discord.gg/bQhjSpdA3S`,** shows up once in the BB's Tour Guide transcript. Every file on disk now uses `2e2tkJx5k5`, so I used that. If `2e2tkJx5k5` isn't a never-expiring invite, tell me.
- **`X-Discord` in a `.toc`:** none of the three addons has it. I added it here as you asked; say if you want it added to the others for consistency.
- **GitHub "About" website field:** empty on Buff-o-Matic and BBsHitList, so there was no earlier format to match. Step 9 sets it to the Discord invite.
- **Issue template config:** none of the three repos has `.github/ISSUE_TEMPLATE/`. The one here is new.
- **Category names, the server ID and the exact status-tag list** aren't in the sessions. I only saw the four status tags named above.
- **Webhook icon:** the others have `discord/<addon>-webhook-icon-1024.png`. This addon has no logo yet, so posts use the webhook's own picture until you add one (see `AVATAR` in `tools/discord_release_post.py`).
- **In-game one-time Discord pop-up:** not built for this addon (it has `/epm discord` and the options button). With four addons announcing the same server it felt like one pop-up too many; say if you want it.
- **CurseForge slug:** I assumed `easy-pet-moves`, following `bbs-hit-list`. It's only real once you create the project.

## Checklist

### 01 Make the role
- [ ] Server Settings > Roles > Create Role, name **Easy Pet Moves**. Colour if you like (green would match its windows).
- [ ] Display tab: "Display role members separately" **off**, "Allow anyone to @mention this role" **off**.
- [ ] Permissions tab: **Clear permissions**, then Save Changes.
- [ ] Drag it to sit just below **Buff-o-Matic**.

### 02 Add the addon tag to the three forums
🧭 BB's Tour Guide · 🎯 BB's Hit List · 🛡️ Buff-o-Matic · 🐾 Easy Pet Moves

- [ ] `#bug-reports` > gear > Overview > Tags > Add Tag: name **Easy Pet Moves**, emoji search `paw`, "Only moderators can apply this tag" off, Save.
- [ ] Same tag on `#suggestions`.
- [ ] Same tag on `#help`.

### 03 Update the forum post guidelines
On each forum's Overview page, replace Post Guidelines with the text below and Save Changes.

- [ ] `#bug-reports`
```
One problem per post. Pick the addon's tag, and search first: someone may have posted it.
BB's Tour Guide: click the bug icon on the next-step frame (or type /bbq report), copy the text and paste it here.
BB's Hit List: name the rare and its zone (hover its row to see the NPC ID), and say whether Questie is installed. The line under the window's toolbar shows where the list came from.
Buff-o-Matic: type /bfm diag and post a screenshot of what it prints. Say who was in the group (their classes, the other paladins) and whether anyone uses PallyPower.
Easy Pet Moves: name the skill, rank and beast (hover the beast's row to see its NPC ID). Type /epm debug and paste the three lines it prints. Say whether Questie is installed.
For any addon, also tell us:
• Addon and version (e.g. Easy Pet Moves 0.1.0-beta1)
• What you did, step by step
• What you expected, and what happened instead
• Lua error, if any: the full text from BugSack/BugGrabber, or turn on /console scriptErrors 1
• A screenshot helps
Title: short and specific, like "Arrow points the wrong way in Silverpine".
```
- [ ] `#suggestions`
```
One idea per post. Pick the addon's tag. Search first, and 👍 an existing post instead of starting a new one.
• What you'd like it to do
• Why: what you were doing when you wanted it (the quest, the rare, the group, the pet, the moment)
• How you'd like it to look or work, if you have an idea
The addons never play for you: they advise, and Buff-o-Matic casts only when you press its button. That won't change.
```
- [ ] `#help`
```
One question per post. Pick the addon's tag.
• Which addon and version (e.g. BB's Tour Guide 0.9.3, Easy Pet Moves 0.1.0-beta1)
• What you're trying to do
• What you tried, and what happened
Is an addon doing something wrong instead? That's a bug: post it in #bug-reports.
```

### 04 Onboarding
- [ ] Server Settings > Onboarding > Customization (Questions) > **Which addons do you use?** > Add an answer: title **Easy Pet Moves**, description **Release pings for Easy Pet Moves (hunters)**, emoji `paw`, role **Easy Pet Moves**. Leave channels empty. Save.
- [ ] Onboarding > Server Guide > Welcome Sign: replace with the text below (286 characters; the limit is 300).
```
Welcome to Grey's Addons, traveler! Home of BB's Tour Guide (quests in order), BB's Hit List (rare mobs), Buff-o-Matic (paladin blessings) and Easy Pet Moves (hunter pet skills) for WoW Forever. Found a problem? Post it in #bug-reports with the addon's tag. Got an idea? #suggestions.
```

### 05 Rules and server description
- [ ] `#rules`: edit your rules message, paste the text below.
```
**Welcome to Grey's Addons**, home of BB's Tour Guide, BB's Hit List, Buff-o-Matic and Easy Pet Moves for WoW Forever.
**1. Be kind.** No harassment, slurs or personal attacks.
**2. Problems go in #bug-reports**, one per post, with the addon's tag. Search first. For BB's Tour Guide, paste the /bbq report text; for Buff-o-Matic, add a screenshot of /bfm diag; for Easy Pet Moves, paste what /epm debug prints.
**3. Ideas go in #suggestions**, one per post. 👍 the ones you want.
**4. Ask in the forums, not in DMs**, so the answer helps the next person too.
**5. No spam or self-promotion** without asking first.
**6. Keep it safe for work.**
**7. No botting, cheating or account trading talk.** The addons advise; they never play for you.
**8. Discord's Terms and Community Guidelines apply.** The Dev's call is final.
Release notes: #announcements (follow it, or pick your addons in Channels & Roles to get pinged).
```
- [ ] Server Settings > Server Profile > Description, and Community > Overview > Server Description: paste this (105 characters).
```
Grey's Addons: four addons for WoW Forever, and more to come. Bug reports, ideas, help and release notes.
```

### 06 The pinned "How to report a bug" post
A forum pins only one post, so it gets a fourth section. Discord's limit is 2000 characters and the three-addon version was already close, so this version is tightened: it's 1,463 characters.

- [ ] Open the pinned post in `#bug-reports`, Edit the first message, select all, paste the text below.
- [ ] … > Edit Tags: tick **Easy Pet Moves** next to the other three.

<!-- PINNED-START -->
```
**How to report a bug**
Make a **New Post** here with a short title, pick the addon's tag, and paste what the steps below give you.
__BB's Tour Guide__
1. Click the **bug icon** on the next-step frame (or type `/bbq report`). It never includes your character's name or realm.
2. Copy that text, paste it, and add a line on what looks wrong. `/bbq why <quest id>` says why a quest isn't in your route.
__BB's Hit List__
1. Name the rare and its zone. Hover its row: the tooltip shows its NPC ID.
2. Say what went wrong, and whether Questie and QuestieDB are installed.
3. Missing rare? Target it, type `/bbhl discovered`, and paste the line it prints.
__Buff-o-Matic__
1. Type `/bfm diag` and take a **screenshot** of what it prints.
2. Say who was in the group: classes, roles, other paladins, and whether anyone uses **PallyPower**.
3. Say what Smart Bless picked and what you expected.
__Easy Pet Moves__
1. Name the skill, rank and beast. Hover the beast's row in the guide: the tooltip shows its NPC ID.
2. Type `/epm debug` and paste the three lines it prints (type it again to turn it off).
3. Wrong arrow? Say where you were standing and which way it pointed.
__Any addon__
• **Lua error:** paste its full text. BugSack and BugGrabber catch them; without them, type `/console scriptErrors 1`.
• A **screenshot** helps a lot.
I'll tag your post as I go: Open → Confirmed → Fixed (with the version that fixes it). "Needs Info" means I asked you something.
```
<!-- PINNED-END -->

### 07 GitHub feed for the new repo (optional)
- [ ] Discord: `#github` > gear > Integrations > Webhooks > the existing webhook > **Copy Webhook URL**. Don't paste it in a chat.
- [ ] github.com/GREYsaurus/EasyPetMoves > Settings > Webhooks > Add webhook. Payload URL: paste, then type `/github` at the end. Content type `application/json`. "Let me select individual events": tick **Issues** and **Releases**, untick Pushes. Add webhook. A green tick means Discord accepted the test ping.

### 08 Release webhook from GitHub Actions
The workflow and script are already in the repo (`.github/workflows/discord.yml`, `tools/discord_release_post.py`). They need a webhook and two settings, which you add yourself so the address never passes through a chat.

- [ ] Discord: `#announcements` > gear > Integrations > Webhooks > **New Webhook**. Name **Easy Pet Moves**, channel `#announcements`. Add a picture if you have one. **Copy Webhook URL**.
- [ ] Save it as a secret (it prompts for the value):
  ```powershell
  gh secret set DISCORD_ANNOUNCE_WEBHOOK --repo GREYsaurus/EasyPetMoves
  ```
- [ ] Discord: Server Settings > Roles > right-click **Easy Pet Moves** > Copy Role ID. Then, with the number in place of `ROLE_ID`:
  ```powershell
  gh variable set DISCORD_ROLE_ID --repo GREYsaurus/EasyPetMoves --body ROLE_ID
  ```
- [ ] Optional, clickable #bug-reports (the same number the other repos use; right-click `#bug-reports` > Copy Channel ID):
  ```powershell
  gh variable set DISCORD_BUGS_CHANNEL_ID --repo GREYsaurus/EasyPetMoves --body CHANNEL_ID
  ```
- [ ] Test after the first full release exists: Actions > Announce on Discord > Run workflow > the tag. Check the post, then delete it.

Betas are skipped by the workflow, like in the other repos, so the first beta post below is yours to paste. Each full release posts by itself; you only click **Publish**.

### 09 Links to the Discord (already written into this repo's files)
- [x] **README.md**: badge on line 3 and the "**Join our Discord: …**" paragraph under it, same wording as Buff-o-Matic.
- [x] **`.toc`**: `## X-Discord: https://discord.gg/2e2tkJx5k5`
- [x] **Issue template**: `.github/ISSUE_TEMPLATE/config.yml` has a "Join our Discord" contact link.
- [x] **In game**: `/epm discord` and the Discord button in the options panel.
- [ ] **CurseForge description**: paste the Description from `curseforge/LISTING.md` (badge and Join line at the top, Discord bullet under Notes).
- [ ] **CurseForge links section**: project settings > Links > add **Discord** = `https://discord.gg/2e2tkJx5k5`.
- [ ] **GitHub About / website field**, once the repo exists:
  ```powershell
  gh repo edit GREYsaurus/EasyPetMoves --homepage https://discord.gg/2e2tkJx5k5
  ```

### 10 Cross-links to and from the other addons
- [x] This README and CurseForge description name the other three addons.
- [ ] In the other three READMEs and `curseforge/LISTING.md` files, the sentence "It's the Grey's Addons server, shared with …" should add **Easy Pet Moves**. Buff-o-Matic's `Discord.lua` `HINT` text names the addons too.
- [ ] Add "More from Grey's Addons" with a link to Easy Pet Moves on the other three CurseForge pages, once this one is approved.

I haven't touched the other three repos. Say the word and I'll make those edits there.

### 11 Announce the beta
- [ ] Wait until CurseForge has approved the project, so the link works for everyone.
- [ ] Paste the post below in `#announcements`. Delete each typed @ name and type it again, picking the role from the pop-up, so they become real pings. Nobody has the new role yet, so this one also pings the other three.
- [ ] Send, then **Publish**.

```
## New addon (beta): Easy Pet Moves 0.1.0-beta1 · for hunters
@Easy Pet Moves @BB's Tour Guide @BB's Hit List @Buff-o-Matic
**Easy Pet Moves** tells hunters when a new pet skill is within reach on WoW Forever, and walks you to a beast that teaches it.
- A pop-up when you can learn a new rank of Bite, Claw, Cower, Dash and the rest: on login, level-up and zone changes
- Says whether your current pet CAN or CANNOT learn it, and why
- Step-by-step guide: stable your pet, pick a beast, tame it, learn the skill, teach it
- Its own arrow with distance, plus map and minimap pins. No TomTom needed
- Data from Petopia Forever: 32 skills, 155 ranks, 455 beasts
**It's a beta, and I need your help with one thing:** Petopia has no coordinates, so the addon ships none. It remembers where you target each beast (and uses Questie's spawn points if you have Questie). Type `/epm export` and post what it shows in #suggestions: your spots go into the next version.
**Get it:** CurseForge · GitHub (links below). In the CurseForge app: right-click the addon > Release Type > **Beta**, or you won't see it.
https://www.curseforge.com/wow/addons/easy-pet-moves
https://github.com/GREYsaurus/EasyPetMoves/releases/tag/v0.1.0-beta1
Want pings for its updates? Pick **Easy Pet Moves** in Channels & Roles.
Found a problem? Post it in #bug-reports with the Easy Pet Moves tag.
```
