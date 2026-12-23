# APEX World Tour

A photoreal-style racing game for Apple Silicon Macs, built in Godot 4.7 with cars and scenery generated from Python/Blender scripts.

Five cars, six destinations. Every time you cross the line you drive through a world gate into the next destination.

**Modes:** race the computer, single player tour, two players (split screen), time trial (with ghost), practice.
**Cars:** Koenigsegg Jesko, Lamborghini Huracán EVO, Porsche 911 Turbo S, Ferrari F80, Bugatti Chiron.
**Destinations:** Côte d'Azur, Swiss Alps, Tokyo, desert, Iceland, Mount Fuji.
**Weather:** dry, overcast, wet, changeable. **Time:** sunrise, day, sunset, night, or a moving clock.

## Install (macOS, Apple Silicon)

1. Unzip `APEX-World-Tour-mac.zip` and drag the app to Applications.
2. Open it once. macOS will block it because it is not notarised by Apple.
3. Go to System Settings > Privacy & Security, scroll down and choose **Open Anyway**.

If that button is missing, run this in Terminal and open the app again:

```bash
xattr -dr com.apple.quarantine "/Applications/APEX World Tour.app"
```

To update from an older version, quit the game and replace the app in Applications. Records, ghosts and settings are kept.

## What changed in 1.1

- **Crash fixed.** It could happen when a race ended or restarted after driving through world gates.
- **Steering no longer sticks to one side.** Stick, D-pad, keyboard and mouse used to be added together; now only the one you touched last steers. The Controls page (main and pause menus) has a live Steering Check.
- **Cornering Help** (race setup and pause menu): Relaxed (the default), Standard or Off. Brakes and power leave grip for steering, and lifting or braking slows the car enough to make the turn. Arrows at the top of the screen show the next corner and turn red with BRAKE when you are too fast.
- **Racing Line** is on by default. Turn it off in race setup.
- **Cars:** new tails and diffusers, wide rear tyres on show, cabins with a driver, tyre tread, drilled discs that glow under braking, road dirt.
- **Scenery:** thicker grass, natural colours, warmer sunrise and sunset, less repetitive road surface, better palms, rooms behind Tokyo's lit windows.

## Controls

| | Keyboard, player 1 | Keyboard, player 2 | Controller |
|---|---|---|---|
| Throttle / brake | W / S (or arrows when alone) | Up / Down | RT / LT |
| Steer | A / D | Left / Right | Left stick |
| Shift up / down | E / Q | . / , | RB / LB or B / X |
| Handbrake | Space | Enter | A |
| Camera | C | / | Y |
| Look back | B | L | Press right stick |
| Back to track | R | Backspace | View / Share |
| Pause | Esc | Esc | Menu / Options |

Mouse steering (Options > Input): move to steer, left button throttle, right button brake, wheel to shift.

## Layout

- `game/` Godot project
- `tools/` scripts that generate cars, worlds, textures, props and sound

See `game/CREDITS.txt` for third-party licences.

If the picture is ever wrong or the app closes at launch, try the alternative graphics driver:

```bash
open "/Applications/APEX World Tour.app" --args --rendering-driver vulkan
```
