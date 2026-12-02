# In-game test plan

Automated first: `python tests/run_tests.py` (3,443 checks against a mocked API). It proves the logic, not the client. Everything below needs the real game.

Setup for every test: copy `EasyPetMoves` into `_forever_\Interface\AddOns\`, `/reload`, then `/console scriptErrors 1` and `/epm debug` (debug on). `/epm reset all` gives a clean character between tests.

## 0. First login (5 minutes, answers the open client questions)

| # | Do | Expect | If not |
|---|---|---|---|
| 0.1 | `/dump (select(4, GetBuildInfo()))` | `16001` | tell me the number: the `.toc` needs it |
| 0.2 | Log in on a hunter, level 10+ | no Lua error; after ~4 s a pop-up or nothing | paste the error |
| 0.3 | Log in on a non-hunter | nothing at all: no chat line, no options entry | bug |
| 0.4 | With a pet out, open **Beast Training** (spellbook, General tab) | debug lines `trainer row …` for each skill, then `Trainer window read: N known pet skills, Beast Training` | **Paste those lines.** This is the least certain part: it assumes Beast Training uses the trainer window with type Pet |
| 0.5 | `/epm debug` twice | three lines: interface, position with coordinates, facing as a number, pet family | if family reads e.g. "Owl" where Data.lua says "Bird of Prey", tell me the exact text |
| 0.6 | Options > AddOns > Easy Pet Moves, and `/epm options` | the panel opens, checkboxes reflect settings, the scale slider resizes the arrow | paste the error |

## 1. Fresh level-up

1. On a hunter about to level, `/epm reset all`, open Beast Training once (so known skills are read).
2. Level up.
3. **Expect:** within ~2 seconds, out of combat, a pop-up for a rank whose pet level is now within reach. If you levelled in combat it waits for combat to end.
4. `/epm list` should show the same skill and the others, with "(this zone)" on the right ones.
5. Cross-check one against Petopia's page: the rank's pet level ≤ your level and the beast's minimum level ≤ your level.

## 2. Wrong-family pet

1. Have a pet whose family can't learn the announced skill (a boar and Claw, a crab and Bite).
2. `/epm start claw` then `/epm stop`, then `/epm check` until Claw is the pop-up (or dismiss others).
3. **Expect:** red line "Your pet (Boar) CANNOT learn Claw R<n>: wrong family." and **no** "Skip guide, use current pet" button.
4. Start guide: the first step is "Stable your current pet".

## 3. Right-family pet

1. Have a pet that can learn it (a wolf and Bite) at a high enough pet level.
2. **Expect:** green "Your pet (Wolf) CAN learn Bite R<n>." with the training point cost, and the **Skip guide, use current pet** button. If you don't know the skill yourself yet, it adds that you still have to learn it first.
3. Lower-level pet: orange "CANNOT learn … yet: it needs pet level N."
4. A pet that already has that rank: blue "already knows".
5. Click **Skip guide**: the guide opens at "Teach … to your pet" (1/1). Teach it in Beast Training. **Expect** the guide to finish by itself ("Done: …"). If it doesn't, click Done and tell me: the pet-spellbook read needs fixing.

## 4. No pet

1. Dismiss or stable your pet. `/epm check`.
2. **Expect:** grey "You have no active pet out.", no Skip button.
3. Start guide: there is **no** stable step; it starts at "Pick a beast to tame".

## 5. The full guide

1. With a pet out, `/epm start <a skill with a beast in your zone>`.
2. **Stable step.** First time in a zone there's no arrow (no stable master known yet). Open any stable master: debug says "Remembered …". Put the pet away: the step completes by itself. Next time in that zone the arrow points to that stable master.
3. **Pick step.** Beasts in your zone are first with a green dot; an orange ? marks ones with no coordinates. Hover a row for the tooltip. Click one, Next.
4. **Travel step.** With Questie installed you get an arrow straight away ("a Questie spawn point"); without it, no arrow until you target the beast once ("Saved where you saw …"), then the arrow appears. Tame it: the step completes when the new pet appears.
5. **Learn step.** Fight until the chat line. **Write down the exact chat line** and whether the step completed. If it didn't: `/epm next`, and send me the line.
6. **Teach step.** Swap pets, open Beast Training, train. Completes by itself or with Done.
7. `/reload` in the middle of a guide: it resumes at the same step with the same beast.

## 6. Zone change

1. `/epm reset`, then cross into a zone where a beast teaches something you don't know.
2. **Expect:** a pop-up about 2 seconds after the zone name appears, for a skill taught *in that zone* only.
3. Walk between subzones: no repeat pop-up for the same skill in the same zone.
4. **Remind me later**, then cross a subzone line: nothing for 15 minutes. Level up: it asks again.
5. **Dismiss this skill**: gone until a higher rank is available; `/epm forget <skill>` brings it back.
6. In a city or a zone with no relevant beasts: nothing.

## 7. Arrow accuracy

The maths assumes map x grows east, map y grows south, and `GetPlayerFacing` is 0 facing north, growing counter-clockwise. Check all of it:

1. Stand somewhere open. Note your coordinates from `/epm debug`.
2. `/epm way <x> <y - 5>` (5 map units **north** of you). Face north (minimap arrow up). **Expect** the arrow straight up and green.
3. Turn left 90° (face west). **Expect** the arrow pointing right.
4. `/epm way <x + 5> <y>` (east of you). Face north. **Expect** the arrow pointing right.
5. Run to a waypoint: the distance counts down in yards and matches what you'd expect (a zone is roughly 2,000 to 4,000 yards across). Under 25 yards: a ping, "You've arrived", arrow gone.
6. Open the world map: a star on the spot. Zoom the map: it stays the same size on the spot. Open the continent map: the star is in the right place there too.
7. Minimap: a star in the right direction, sliding to the edge when far. Turn on "Rotate Minimap" and check it still points right.
8. Set a waypoint in a neighbouring zone (start a guide for a beast there): distance shown, direction sensible; from another continent it says "in <zone>".
9. Enter a dungeon with a waypoint set: "no position here", no errors. Leave: it works again.
10. `/epm clear`, and right-click the arrow: both clear it. Drag the arrow, `/reload`: it stays put. Lock it in the options: it won't drag.

If the arrow is mirrored or 90° off in step 2 to 4, tell me which step and which way: it's a one-line sign fix in `Navigation.lua`.

## 8. Combat and taint

1. Level up or change zone **in combat**: no pop-up until combat ends.
2. With the guide open, fight, open the map, use the action bars, target with the unit frames: no "action blocked by an addon" message. (Nothing in the addon is a secure frame, so none is expected.)
3. Check `Logs\taint.log` after `/console taintLog 1` and a session with the world map open and a waypoint set: no lines naming EasyPetMoves.

## 9. What to send me

- The answers to 0.4, 0.5 and 5.5 (they settle the three client assumptions).
- Any arrow direction that's wrong, with the step number.
- `/epm export` after a play session: those lines go into `Data.lua` as verified coordinates.
