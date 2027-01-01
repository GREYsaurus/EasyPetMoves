# Changelog

Newest first. One section per version, headed `## <version> (<date>)`, with plain bullets written for players. The newest section is what the Discord release post quotes.

## 0.2.3 (2027-01-01)

- Fixed: getting out a pet you already had could complete the "Go and tame it" step.
- Fixed: the "teach it" step completed while the pet that taught you the skill was still out. It now waits for the pet you want to teach.
- Fixed: targeting the beast you're after counted as arriving right away. The arrow now points to where you found it.
- Fixed: some stable masters were saved as "Unknown".
- The pop-up's "see the list" link no longer closes the skill list when it's already open.
- Forgetting a skill, or resetting, also clears its reminders.

## 0.2.2 (2026-12-07)

- Skill list: "Ignore what my pet can't learn" ignores every skill your current pet's family can't learn, in one click.
- Skill list: "Un-ignore all" on the Ignored tab brings back every ignored or skipped skill and drops zone reminders. Click it twice to confirm.

## 0.2.1 (2026-12-04)

- Skills taught by the pet trainer (Growl, Great Stamina, Natural Armor and the resistances) are gone from the pop-up, the skill list and the guide. Every pet can learn them at a pet trainer, so there's nothing for the addon to help find.

## 0.2.0 (2026-12-04)

- New skill list window: every pet skill with its ranks, the beasts that teach each rank and whether your pet can learn it. Click a beast and Start guide to be taken there. Open it with the minimap button, /epm list or the pop-up's "see the list" link.
- The list's Ignored tab shows skills you've dismissed or ignored and your zone reminders, with Stop ignoring to bring them back.
- A minimap button: click for the skill list, right-click for settings, shift-click for the guide, drag to move. Hide it in the settings or with /epm minimap.
- /epm learnable prints what you can learn now in chat (what /epm list used to do).

## 0.1.1 (2026-12-04)

- Fixed: taming the right beast didn't complete the "Go and tame it" step. It now completes when your new pet knows the skill, or is a new pet of a family that teaches it. Getting an old pet out of the stable still doesn't count.

## 0.1.0 (2026-12-03)

First full release for WoW Forever. For hunters only; other classes never see it.
- Tells you when a new pet skill is available at your level or in your zone, and whether your current pet can learn it.
- A step-by-step guide to get it: stable your pet, pick a beast, go and tame it, learn the skill, then teach it to your pet. Most steps complete by themselves.
- Its own arrow with distance, plus world map and minimap pins. No TomTom needed; Questie's spawn data is used if you have it.
- Warns when the beast lives in another zone, with "Remind me in <zone>" on the pop-up and a snooze button on every guide step.
- Data from Petopia Forever: 32 pet skills, 155 ranks, 455 beasts that teach them.
- Fixes since the betas: getting an old pet out of the stable no longer counts as taming, and releasing your pet completes the stable step.

## 0.1.0-beta2 (2026-12-02)

- A cleaner look: soft dark panels with a thin gold accent, the game's title font, step progress bars, and a beast list in tidy columns.
- The "New pet skill" pop-up opens where you keep the guide, and both remember that spot.
- Releasing your pet now completes the "Stable your current pet" step, same as stabling it.
- The guide always comes back after a /reload, even if something goes wrong with the arrow.
- Fixed: taking your old pet out of the stable no longer counts as taming the beast. The "Go and tame it" step now waits for a pet tamed from one of the beasts that teach the skill.
- The guide's caption no longer runs into the step bars with long skill names.
- Warns when no beast for the skill lives in your zone ("None in Durotar. They're in Mulgore.").
- "Remind me in <zone>" on the pop-up: quiet about that skill until you get there, then it's announced again.
- The guide has a snooze button on every step: "Remind me in <zone>" when the beast is elsewhere (the guide comes back, with your progress, when you arrive), otherwise "Remind me later" (15 minutes). /epm guide brings it back sooner.

## 0.1.0-beta1 (2026-12-02)

- Small, plain windows: a dark panel, text and text-only buttons.
- First beta for WoW Forever (interface 16001).
- Announces a pet skill you can learn at your level or in your zone, on login, level-up and zone changes.
- The pop-up says whether your current pet can learn it: by family, by pet level and by what it already knows.
- Step-by-step guide: stable your pet, pick a beast, go and tame it, learn the skill, teach it to your pet. Steps complete by themselves where the game lets the addon see it.
- Its own arrow with distance, plus world map and minimap pins. No TomTom needed.
- Data from Petopia Forever: 32 pet skills, 155 ranks, 455 beasts that teach them.
- No coordinates are shipped yet. The arrow uses spots you've seen yourself, or Questie's spawn data if Questie is installed.
