# Dino Hatchery

A local 1v1 2D platform fighter made with [Godot 4.4](https://godotengine.org/download).

## Play

Open Godot, import `project.godot` and press F5.

## Modes

- **Solo:** a side-scroller. Each area has two enemies, one on the floor and one on a platform. Defeat both to scroll to the next area. 3 lives, 100 points per enemy.
- **Co-op:** online play with an invite link, coming soon.
- **1v1:** coming later.

**Parrying is your only weapon in solo.** The enemies fire lasers: a standing shot, or a short hop with two shots. Shield on time and a power shield (frames 1-2) sends the laser back and defeats whoever fired it. A parry on frames 3-6 only protects you.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Run | A / D | Stick or D-pad |
| Jump (again in the air) | Space or W | A |
| Crouch, or fast fall while falling | S | Stick or D-pad down |
| Shield / parry | Left Shift | Right bumper |
| Drop through a platform | Shield, then tap S | Shield, then down |
| Toss egg (1v1 only) | F | X |
| Restart / menu | R / Esc | Start / Back |

A small arrow under the dino shows when you can fast fall. You can't during the double jump.

## Crouch, shield and parry

Timing follows Melee Yoshi as described by [The Yoshi Guide](https://www.theyoshiguide.com), in frames at 60 per second.

- **Crouch** takes 7 frames to go down and 8 to get up, and shrinks the hurtbox so spitter seeds pass overhead.
- **Shield** puts the dino at full height at once, so you can duck and then pop up into a hit.
- **Frames 1-6:** the dino is curling up and invincible. An attack is parried, and you can jump out.
- **Projectiles** bounce back on frames 1-2 and are only blocked after that.
- **Frame 7 on:** you are in the egg and cannot jump. Getting out takes 16 frames.

This simplifies Melee, where Yoshi's powershield and shield bubbles can also be hit during frames 3-6 and stop the jump.

### Indicators

| What you see | Meaning |
|---|---|
| Cyan glow | Frames 1-2: parries attacks and reflects projectiles |
| Gold glow | Frames 3-6: parries attacks |
| "PARRY!" | The parry worked |
| Green glow | The 2-frame 0 degree waveland window is open |

## Jumping

Jumps from the ground have a 5-frame jumpsquat, which ducks the hurtbox low. Let go of Jump during it for a short hop. 

## Air dodge, waveland and wavedash

Press Shield in the air to dodge toward the direction held (Jump counts as up). You can't be hit on frames 4-29, and you're helpless afterwards until you land.

- **0 degree waveland:** double jump up through a raised platform, then hold only Left or Right and press Shield just as your feet pass above it. The window is 2 frames (1/30 of a second). Early or late gives an ordinary flat air dodge.
- **Wavedash:** Jump, then hold Down and a direction with Shield as you leave the ground.

Landing from a dodge costs 10 frames, and then you can act while still sliding.

## Egg toss

The egg leaves your hand 18 frames into a 54-frame throw, flies in an arc and bursts on contact. Tap for a short, low throw, or hold Toss to throw farther and higher.

To parry an egg, crouch, then press Shield as it arrives. A hit on frames 1-6 is parried and you can jump out; on frames 1-2 the egg is thrown back.

## Double jump

Press Jump again in the air. Like Yoshi's, it follows a set path for 70 frames: a brief dip, a floating rise until frame 54, then a fall.

- **Armor:** while in it (white rim), you take damage but ignore knockback until your opponent has hit you a few times. Stronger hits push you only by the amount over the armor.
- **Cancel:** toss during it to cut the rise short. This also drops the armor.

## Phones

The left pad's halves run, and its rounded bottom crouches or fast falls. Jump is the oval behind Shield: tap it, or slide from Shield into it.

## Play in a browser

Once GitHub Pages is on (Settings, Pages, Source: GitHub Actions), every push to `main` publishes the game to <https://saunderscox.github.io/dino-hatchery/>. On a phone, turn it sideways.

## Credits

The font is [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka), used under the SIL Open Font License (`fonts/OFL.txt`).


Movement and shield timing is based on how Yoshi plays in Super Smash Bros. Melee, using [The Yoshi Guide](https://www.theyoshiguide.com/home) as a reference. Some values are tuned or simplified for this game.

This is a fan-inspired, original project. It is not affiliated with or endorsed by Nintendo or The Yoshi Guide, and uses no art, sounds or code from their games or site.
