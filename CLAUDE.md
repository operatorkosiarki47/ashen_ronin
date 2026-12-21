# Ashen Ronin — notes for Claude

2D boss-rush parry game (renamed from "Parry the Platypus"; `settings.gd` copies old saves from the old user folder once) (Sekiro / Nine Sols style). Hero: the Ashen Ronin. Godot 4.8, GDScript, hand-written `.tscn` files. Branch: `feature/player-movement`.

## Working with the user
- No coding background, and they don't want explanations or teaching. Do the work, then report briefly: what changed and anything they must do.
- **Run tests only when the user asks.** After changes, a compile check (`--import`) is enough. No screenshots unless they're needed or asked for.
- Commit when a request is finished. End commit messages with the Co-Authored-By line.
- `.exe` export needs export templates; the user installs them. Never write into %APPDATA% yourself.

## Commands (Git Bash)
- Godot console: `/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe`
- Compile check (also needed after adding a `class_name`): `"$G" --headless --path . --import`
- **All tests, in parallel (~2.5 min):** `tests/run_tests.sh` · some tests only: `tests/run_tests.sh fox music` · `-j N` jobs (default 6)
- One test: `"$G" --headless --path . -s res://tests/test_X.gd`
- Screenshot: run non-headless with `SHOT_DIR` set and ON THE SECOND SCREEN (`--position -1700,80`; user rule for any test window), then `root.get_viewport().get_texture().get_image().save_png(...)`. Delete temporary `tests/_*.gd` (and `.uid`) files afterwards.
- No Python. Use perl or sed. In perl replacements, escape `@` and `$` (`\@export`, `\$Node`). For non-ASCII text (Ō, ·, —) run perl with `-CSD -Mutf8`: a plain perl edit that inserts a `\x{...}` character re-encodes the whole file and garbles every existing symbol.

## Layout
- `player/player.gd`: the hero. Signals `attack_resolved(result, attack)`, `action_started(what)`, `died`.
- `enemies/boss_base.gd`: `BossBase` (states, windups, deflect cue, enrage, second phase). Signals `fell`, `risen`, `defeated`. Every boss extends it.
- `enemies/boss_mind.gd`: the adaptive AI (reads player habits, picks tactics).
- `levels/<boss>_arena.tscn` + `levels/boss_arena.gd` (fight flow, end screen, music hooks). `levels/arena_decor.gd` is the arena art (floor baked once).
- `ui/main_menu.gd`: `FIGHTS` = the ladder `[name, place, arena, potions, difficulty]`, easiest to hardest. `effects/progress.gd` stores unlocks.
- `effects/run.gd` (autoload `Run`): mode normal / hard / rush, `intro_pending` (set when a boss is PICKED, not on retry), rush state. Hard-mode and rush numbers live here.
- `levels/boss_arena.gd`: also fight stats, `rank_for()`, records (`Progress.submit_record`), rush flow, intro (`ui/boss_intro.gd`), crosshair (`ui/crosshair.gd`).
- `player/knife.gd`: throwing knives (Ctrl, `throw` action). Player: `receive_blast()`, mikiri (`_try_mikiri`, dodge INTO a red attack), `damaged` signal. Boss: `receive_mikiri()`, `receive_blast()`, `windup_scale`.
- `ui/qte.gd`: the RECKONING skill check (Dead by Daylight style: one sweep, good + great zone; `SETS` 1 per boss, `TUNE` speed/zones per boss, variants fast/reverse). `BossBase.reckoning_parries` (per boss, in the .tscn) parries IN A ROW -> `combo_mastered` (cooldown 6 s; getting hit or dodging a blockable hit resets `parry_chain`) -> `boss_arena._on_combo_mastered` (0.1 s beat, short slow-mo, pause, check, `boss.receive_reckoning` = a critical hit, x1.25 when GREAT). Off in tests (`Run.reckonings_enabled`); tests press with `qte.test_strike`.
- `levels/barrel.gd`, `levels/hazard.gd` (vents / falling things): placed by `ArenaDecor._add_dangers()` (`DANGERS` table).
- `levels/finisher.gd`: phase-break cinematic (`play_phase_break`) and the FATALITY (`play_fatality`; `ENDS` = style + epitaph per boss). Boss: `awaits_fatality` -> `_kneel_for_fatality` -> `finish_him` signal -> arena waits for a click -> `complete_fatality()`. Off in tests (`Run.finishers_enabled`).
- Boss tells: `BossBase._peril_warning()` (red 危 sign, `effects/peril_sign.gd`) on every unblockable windup; `signature_move` / `signature_sound` per boss.
- WEAPONS: `player/weapons.gd` (WEAPONS data: stats overrides, reach/arc, style swing/thrust, flags reckoning/armor/charge/bleed/dodges/blink/embers/ward/guard_push). `player.equip(id)` (reads `Progress.weapon` in _ready; per game file, section "loadout"), `has_flag()`, WEAPONS section at the end of player.gd (charge, lunge, casts, `_armored`, `_shadow_step`). Art `player/weapon_art.gd` (katana keeps its .tscn nodes). Bolts `player/ember_bolt.gd`; bleed/burn `player/afflictions.gd` (`BossBase.can_take_status/take_status_damage`). Menu `ui/character_panel.gd` (main_menu `_add_character_panel`). HUD weapon box (embers, dodges, charge). Test: `tests/test_weapons.gd`.
- MORE WEAPONS: kusarigama (charge_kind "whip" = longer lash `_arc_override`, flag reel = `_reel_to`), fists (flag momentum: `momentum` 0-8, +8%/stack, reset by `_take_damage`), bow (flag arrows: `_cast = "arrow"`, `EmberBolt.arrow`, charge_kind "shot"). Q WEAPON ARTS: action "skill", `try_art()`, `art_timer`, weapons.gd "art" {name, cooldown, text}. MASTERY: `Progress.mastery` (xp per weapon), `Weapons.MASTERY_XP/PERKS/mastery_for`, `player._apply_mastery()` (before charms), `_mastery_line` in boss_arena. TRIALS: `Weapons.TRIALS` arena -> [weapon, title], `Progress.totals.trials`, `_trial_line`. TRAINING: `Run.pick_training()` / `is_training()`, `levels/training.gd` (Warden arena, AI off, never dies, T = fights back). Reckoning CHAIN: a PERFECT runs a 2nd QTE "ReckoningChain" -> `receive_reckoning(score, perfect, chain)`. Weapon sounds `swing_<id>`/`hit_<id>` (`_weapon_sound`), trail colour weapons.gd "trail". Taunts `ARMS` per weapon (BossMind "arms" tactic).
- CHARMS: `player/charms.gd` (CHARMS: mods [prop, mul/add, v] + flags leech/kindling/reaper/extra_potion/fragile; unlocked by slaying its boss; SLOTS 2). `Progress.charms`, `player.wear_charms()`, `has_charm()`, `_apply_charms()` after the weapon stats. UI: charm view in character_panel.
- Player: parry streak (`_add_to_streak`, knife every 4 deflects, 2 from 12), dodge counter (`_perfect_dodge`, `counter_timer`, `_begin_counter_swing`).
- Modifiers: `Run.MODIFIERS` (+ ASHEN DEATH = all), applied in `boss_arena._apply_modifiers`, rank bonus. Achievements: `effects/achievements.gd` LIST, `Progress.unlock(id)` (auto-unlocks "legend"), toast `ui/achievement_toast.gd`.
- Secret boss: `enemies/ronin.gd` (extends duelist.gd; knives, slip-dodge), `levels/ronin_arena.tscn` (theme "peak"), `MainMenu.SECRET_FIGHT` (NOT in FIGHTS; card shows after every boss beaten on hard). Music THEMES = bosses + menu + ronin.
- Taunts: `effects/taunts.gd` LINES (meet / kill per boss key), `effects/taunt_bubble.gd`, `boss_arena._taunt()`. Setting `Settings.taunts`; off in tests (`Run.taunts_enabled`).
- Game files: `ui/save_select.tscn` is the MAIN SCENE (pick a file -> main menu). `Progress.use_slot(n)` (user://save_N/progress.cfg + settings.cfg), `slot_info`, `delete_slot`; old root saves move into file 1 once. Boss memory: `Progress.minds` (per boss key), `BossMind.to_state()/restore()`, saved by `boss_arena._remember_mind()` only in normal mode without modifiers; skipped when `Progress.persist` is false (tests).
- Mind upgrades: `_style_bias` (combo shape vs your habits), tactic "lead" (`aim_lead`, used in `BossBase._face_player` during windups), `on_mikiri`, knives raise `distance`. Weapon reading: tactic "arms" (`ARMS` per weapon: odachi fast combos, daggers long strings, yari/talisman rush), on after 15 s or at once if `arms_known` has the weapon (saved; the tactic itself is not). Taunts: `AGAIN` lines when the boss remembers you.
- Controls: `Settings.ACTIONS`, `rebind()`, `key_name()/key_short()`, `reset_controls()`, saved in section "controls"; UI in `settings_panel.gd` (_add_controls).
- Unlocks: every boss (and the Ronin) is open. Challenges stay locked: hard mode per boss after a normal win, modifiers after any win (and only apply to slain bosses), rush after all eleven.
- Sound: `Sfx.play_ambience()/stop_ambience()` (arena loops, `ArenaDecor.AMBIENCE`), footsteps ("step", "step_heavy"; `BossBase.step_sound`), boss voices `play_voice` on their own channels. Music is STEREO (composer `main_side`/`rise_side`, `PAN`, `WIDE`, `_hall`), MUSIC_VERSION 2.
- Graphics: `GameFeel.add_glow()` (WorldEnvironment bloom, LDR; NOT hdr_2d, which darkens everything), setting `Settings.bloom`. `effects/atmosphere.gdshader` fog + light shafts per theme (`ArenaDecor.ATMOS`). Fighters: "Visual" is a CanvasGroup with `effects/ink.gdshader` (outline + rim light, `GameFeel.ink`, rim tinted per arena via `set_ink_rim`); `effects/cast_shadow.gd` stretches a shadow away from the nearest light in group "shadow_lights" (`GameFeel.soft_shadows`, props have LightOccluder2D). Floor: `_stone()` bevels + `effects/floor_detail.gdshader` (`FLOOR_DETAIL` per theme). Hits: `GameFeel.flash_light()`, additive flares. Shader noise uses a sin-free hash (sin hashes made blocky fog).
- Comfort: `Settings.shake_amount`, `flash_amount`, `colorblind` (`peril_color()`, `cue_color()`).
- Build: `.github/workflows/build.yml` exports the .exe on GitHub (manual run or a `v*` tag makes a Release).
- Autoloads: `Settings`, `Sfx` (synthesized sounds, cache `SOUND_VERSION`, bump it when a sound changes), `Progress`, `Music` (boss themes from `effects/music_composer.gd`, built in a background thread, cached in `user://music_cache`, bump `MUSIC_VERSION` when a theme changes).
- `effects/game_feel.gd`: hitstop, shake, floating text, glints, shared unshaded material. `effects/deflect_cue.gd`: the timing ring.
- `tests/fixtures/`: the training dummy (test equipment only; not in the game, and the export excludes `tests/*`).

## Gotchas
- Test scripts must not name autoloads or new `class_name`s at compile time. Use `root.get_node("Settings")`, `get_node("/root/Sfx")`, etc. Game scripts that tests preload must do the same (e.g. `main_menu.gd`, `deflect_cue.gd`).
- `await process_frame` resumes before nodes process that frame. Wait 2–3 frames before checking.
- Tests use per-process files (`user://test_settings_<pid>.cfg`, `user://test_progress_<pid>.cfg`) so parallel runs don't collide. Never touch the real settings or progress files. Progress and Music detect a test run (main loop has a script) and don't persist or build.
- Tests: intros, hazards, barrels, reckonings and finishers are OFF (`Run.intros_enabled`, `Run.hazards_enabled`, `Run.finishers_enabled`); a test turns them on itself. Menu theme key is "menu" (THEMES has bosses + 1).
- Packed arrays are passed by reference in Godot 4 (the synth relies on this).
