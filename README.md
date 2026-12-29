# Dino Hatchery

A local 1v1 2D platform fighter made with [Godot 4.4](https://godotengine.org/download).

## Play

Open Godot, import `project.godot`, and press F5.

| Action | Player 1 | Player 2 | Controller |
|---|---|---|---|
| Move | A / D | Left / Right | Stick or D-pad |
| Jump (press again in the air) | W | Up | A |
| Attack | F | L | X |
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

## Jumping

Jumps from the ground have a 5-frame jumpsquat, which ducks the hurtbox low. Let go of Jump during it for a short hop. The second jump, in the air, is instant.

## Co-op: Egg Trail

Choose it on the menu with Jump. Run right together to reach the nest. Headbutt the walkers, and parry the spitters' seeds (frames 1-2) to send them back. Each dino has 3 hearts, and you share 5 lives.

## Versus

Knock your opponent off the stage. The higher their damage %, the farther they fly. Each player has 3 lives.
