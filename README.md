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

- **Crouch** ducks the dino in 4 frames and shrinks its hurtbox, so spitter seeds pass overhead.
- **Shield** puts the dino at full height on its first frame while an egg closes around it (8 frames, at 60 per second). So you can duck, then pop up into a hit to parry it.
- **Frames 1-5:** a hit is parried, and you can still jump out.
- **After frame 5:** you are committed. Hold to stay in the egg; releasing costs 16 frames while it opens.
- The egg wears down while held and when hit. If it breaks, you are stunned.

## Jumping

Jumps from the ground have a 5-frame jumpsquat. Let go of Jump during it for a short hop. The second jump, in the air, is instant.

## Co-op: Egg Trail

Choose it on the menu with Jump. Run right together to reach the nest. Headbutt the walkers, and parry the spitters' seeds to send them back. Each dino has 3 hearts, and you share 5 lives.

## Versus

Knock your opponent off the stage. The higher their damage %, the farther they fly. Each player has 3 lives.
