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
