# Dino Hatchery

A 2D dinosaur platform game, played solo or online with a friend, made with [Godot 4.4](https://godotengine.org/download).

## Play

Open Godot, import `project.godot` and press F5.

## Modes

- **Solo:** side-scroll through the areas, reflecting lasers. A reflect scores 100, or 200 if you jump out of the shield; any other parry you jump out of scores 200; and each enemy defeated scores 100. Clearing an area adds 300 and 1 egg.
- **Co-op:** the same level with a partner, sharing 3 lives. Press **START**, send the invite link, and the game begins when they open it. After a game over, either player can restart.
- **1 v 1:** online by invite link like co-op, or **VS COMPUTER** (it walks, jumps, grabs eggs and throws them, but doesn't shield). You each have 3 hearts, and lose one when an egg hits you or you fall off. You each start with 2 eggs, a new one appears on the stage every 6 seconds, and you can carry as many as you collect. Dots show where your egg will fly: they follow the mouse, or on a phone hold your finger on the level and let go to throw. One of three stages is picked at random, and its platforms hold still.

### Eggs and bosses

- **Left click** (or tap the level on a phone) to toss an egg in an arc to that spot. As in Melee it takes 54 frames and leaves on frame 18, and you are stuck on the ground until it ends.
- Eggs break on whatever they hit. A shield can reflect or parry one, like a laser.
- You start with 2 eggs and get 1 more for each area you clear. An enemy defeated with an egg is worth 50.
- Beating a boss gives an extra life. Every third area is a boss (not designed yet) with 5 health. Each egg or reflected laser takes 1.

### How online play works

The two browsers connect directly to each other (WebRTC). A small server (the Planatee backend, `/api/game/rooms`) passes the connection details between them under a room code. If they can't connect directly within a few seconds, that server relays the game instead (`/api/game/relay`), which adds some delay. Button presses are packed to a few dozen bytes, and relayed games send them 30 times a second instead of 60. Each side runs the whole game, guesses the partner's buttons and rewinds when a guess was wrong (rollback, `rollback.gd`). Your own presses take effect one frame later. The swinging platforms hold still in co-op.

## Scoreboards

**SIGN IN** on the menu uses a Google account through [Planatee](https://planatee.onrender.com). **SCORES** shows the top ten for each mode, by Planatee username. **RENAME** changes it, here and in Planatee:

- **Solo:** your best score.
- **Co-op:** the best score of each pair. You and one friend have one record; you and another friend have a different one. Both players need to be signed in.
- **1 v 1:** wins and losses. Both players need to be signed in; games against the computer don't count.

Signed-in players also have their username over their dino in co-op and 1 v 1, and online partners see it. Sign in before opening an invite link, since signing in leaves the page. Scores are sent by the game itself, so treat the boards as friendly ones.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Run | A / D | Stick or D-pad |
| Jump (again in the air) | Space or W | A |
| Crouch, or fast fall while falling | S | Stick or D-pad down |
| Shield / parry | Left Shift | Right bumper |
| Parry button (shields, then jumps out for you) | E | Y |
| Drop through a platform | Shield, then tap S | Shield, then down |
| Toss an egg | Left click (tap the level on a phone) | none yet |
| Restart / menu | R / Esc | Start / Back |

A small arrow under the dino shows when you can fast fall. You can't during the double jump.

## Crouch, shield and parry

Timing follows Yoshi in Melee, in frames at 60 per second.

- **Crouch** takes 7 frames to go down and 8 to get up, and ducks under head-high shots.
- **Shield** puts the dino at full height at once. Crouch first and your head rises into the shot: a crouch parry.
- **Frames 1-2:** reflect projectiles. Attacks hit your invincible body: a parry.
- **Frames 3-6:** the shield covers your body. Only hits touching just your head can be parried.
- **Jump out on frames 2-6** to finish the parry. A blocked hit takes the jump away.
- **After a parry:** you are invincible only until you jump. The attack you parried can't hit you again, but the next one can.
- **Tip:** a parry is much easier if you crouch first, then shield, then jump quickly, because your head rises into higher shots.
- **Parry button:** one press shields and jumps out after frame 6. You only time the press.
- **Frame 7 on:** you're in the egg. Getting out takes 16 frames.

The dino's standing and crouching hurtboxes and the shield's size are measured from the guide's pictures of Yoshi.

## Jumping

Jumps from the ground have a 5-frame jumpsquat, which ducks the hurtbox low. Let go of Jump during it for a short hop. 

## Air dodge, waveland and wavedash

Press Shield in the air to dodge toward the direction held (Jump counts as up). You can't be hit on frames 4-29, and you're helpless afterwards until you land.

- **0 degree waveland:** double jump up through a raised platform, then hold only Left or Right and press Shield just as your feet pass above it. The window is 2 frames (1/30 of a second). Early or late gives an ordinary flat air dodge.
- **Wavedash:** Jump, then hold Down and a direction with Shield as you leave the ground.

Landing from a dodge costs 10 frames, and then you can act while still sliding.

## Egg toss

Click or tap where you want the egg. It leaves your hand 18 frames into a 54-frame throw, flies in an arc and breaks on whatever it hits. You're rooted on the ground until the throw ends: the dino squints, sweats, puffs and glows red until you can act again.

In 1 v 1 an egg knocks the other dino back and takes a heart. Eggs follow the same rules as lasers: reflected on frames 1-2 of the shield.

## Double jump

Press Jump again in the air. Like Yoshi's, it follows a set path for 70 frames: a brief dip, a floating rise until frame 54, then a fall.

- **Armor:** while in it (white rim), a hit still costs a heart, but doesn't knock you back.
- **Cancel:** toss during it to cut the rise short. This also drops the armor.

## Phones

The left pad's halves run, and its rounded bottom crouches or fast falls. Jump is the oval behind Shield: tap it, or slide from Shield into it. To toss an egg, drag from EGG to aim and let go, tap EGG to lob one ahead, or tap the level.

## Play in a browser

Once GitHub Pages is on (Settings, Pages, Source: GitHub Actions), every push to `main` publishes the game to <https://saunderscox.github.io/dino-hatchery/>. On a phone, turn it sideways.

## Credits

The font is [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka), used under the SIL Open Font License (`fonts/OFL.txt`).


Movement and shield timing is based on how Yoshi plays in Super Smash Bros. Melee, using [The Yoshi Guide](https://www.theyoshiguide.com/home) as a reference. Some values are tuned or simplified for this game.

This is a fan-inspired, original project. It is not affiliated with or endorsed by Nintendo or The Yoshi Guide, and uses no art, sounds or code from their games or site.
