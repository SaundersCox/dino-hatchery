# Dino Hatchery

A local 1v1 2D platform fighter made with [Godot 4.4](https://godotengine.org/download).

## Play

Open Godot, import `project.godot`, and press F5.

| Action | Player 1 | Player 2 | Controller |
|---|---|---|---|
| Move | A / D | Left / Right | Stick or D-pad |
| Jump (press again in the air) | W | Up | A |
| Toss egg | F | L | X |
| Crouch | S | Down | Stick or D-pad down |
| Shield / parry (on the ground) | G | K | Right bumper |
| Rematch | R | R | Start |
| Menu | Esc | Esc | Back |

On the menu, use Left / Right to pick your color, Jump to change the stage and Attack to ready up.

Stages: **Low Nest** (platforms near the ground), **High Nest** (platforms high up) and **Seesaw** (medium height, with the side platforms taking turns going up and down).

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

## Co-op: Egg Trail

Choose it on the menu with Jump. Run right together to reach the nest. Toss eggs at the walkers, and parry the spitters' seeds (frames 1-2) to send them back. Each dino has 3 hearts, and you share 5 lives.

## Versus

Knock your opponent off the stage. The higher their damage %, the farther they fly. Each player has 3 lives.

## Phones

On a touchscreen, buttons for player 1 appear on screen. The left pad's halves run left and right, and its rounded bottom crouches, so you can slide from running into a crouch. Slide your thumb from Shield up the curved strip to Jump to jump out of the shield. Player 2 has no controls there until online play is added, so in Versus it tosses eggs at you for practice.

## Play in a browser

Once GitHub Pages is on (Settings, Pages, Source: GitHub Actions), every push to `main` publishes the game to <https://saunderscox.github.io/dino-hatchery/>. On a phone, turn it sideways.

## Credits

Movement and shield timing is based on how Yoshi plays in Super Smash Bros. Melee, using [The Yoshi Guide](https://www.theyoshiguide.com/home) as a reference. Some values are tuned or simplified for this game.

This is a fan-inspired, original project. It is not affiliated with or endorsed by Nintendo or The Yoshi Guide, and uses no art, sounds or code from their games or site.
