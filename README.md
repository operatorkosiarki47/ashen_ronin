# Ashen Ronin

A 2D boss-rush parry game in the spirit of Sekiro and Nine Sols.
Eleven bosses, each with two phases, an adaptive AI that learns your habits,
and a fatality for every one of them. Beat them all on hard and something
waits for you on the Ashen Peak.

![The menu](docs/menu.jpg)

![A red PERIL warning: dodge it](docs/peril.jpg)

![A mastery tree for every weapon](docs/tree.jpg)

**Contains blood and very crude language** (every boss trash-talks you).

Made with [Godot 4.8](https://godotengine.org). All art, music and sound are
original and made by code in this project (see `tools/`).

## Play

Download `ashen_ronin_windows.zip` from the **Releases** page, unzip it and run
`ashen_ronin.exe`. Windows may warn about an unknown publisher: choose
*More info*, then *Run anyway*.

New here? Pick **Tutorial** in the menu: seven short lessons, about two minutes.

## Update to a new version

The game does not update itself. To get a newer version:

1. Close the game.
2. Download `ashen_ronin_windows.zip` from the
   [latest release](https://github.com/operatorkosiarki47/ashen_ronin/releases/latest).
3. Unzip it into the folder where you keep the game and choose
   *Replace the file* when Windows asks.
4. Run `ashen_ronin.exe`.

Your progress and settings are safe: they are kept apart from the game, in
`%APPDATA%\Godot\app_userdata\Ashen Ronin`. Don't delete that folder.

## Controls

| Action | Key |
|---|---|
| Move | W A S D |
| Attack | Left click |
| Deflect | Right click (time it as the blow lands) |
| Dodge | Space (dodge INTO a red thrust for a mikiri) |
| Throw knife | Ctrl |
| Heal | R |
| Weapon art | Q |
| Pause | Esc |

Keys can be changed in Settings > Controls.

## How to fight

- **White glint**: deflect it. A perfect deflect breaks the boss's posture.
- **Red 危 sign**: unblockable. Dodge it.
- **Parry streak**: every 4 deflects in a row give you a knife back.
- **Perfect dodge**: dodge at the last instant and your next strike is a counter
  (the ring at your feet shows the window).
- **The Reckoning**: parry 3-5 blows in a row (it depends on the boss) for a skill check; hit it and you land a critical hit.
- **Weapons**: pick one in the Armory: the Katana (parry master, keeps the Reckoning), the Ōdachi (slow, unstoppable, charged overheads), Twin Fangs (bleed, two dodges, shadow step), the Yari (long thrusts, charged lunge) the Ember Talisman (ash bolts, fireballs, a fire ward), the Kusarigama (chain lash, reel in), Iron Fists (momentum flurries) or the Yumi (arrows, full draws). Each has a weapon art on Q, a mastery tree of 21 skills, and boss trials; "Train with it" opens a training room. Charms (one per boss slain) twist any build.
- **They learn**: every boss studies how you fight and counters it, and remembers you next time.
- **Modifiers** (on the menu) make a fight harder for a better rank.
  ASHEN DEATH turns all of them on at once.

## Run from source

1. Install [Godot 4.8](https://godotengine.org/download).
2. Open `project.godot` in Godot and press F5.

## Build the .exe

On your own PC: in Godot, *Editor → Manage Export Templates → Download and
Install*, then *Project → Export → Windows Desktop → Export Project*. The game
is written to `build/ashen_ronin.exe`.

On GitHub: the **Build game** workflow (Actions tab) builds it for you. Push a
tag such as `v1.0` and it also makes a Release with the game attached.

## Tests

```
tests/run_tests.sh
```
