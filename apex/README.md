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

## Browser update, 1.3.2 (the Mac app stays on 1.3.1)
- Sound works: the mixer's master channel had come loose from the speakers in browsers. Looping engine sounds are now seamless too.
- Smoother: Balanced graphics use the lighter sharpness and edge settings that 1.2 had, and the automatic resolution no longer keeps changing during a race. High and Ultra keep the sharper picture.

## What changed in 1.3.1

- **Turn arrows point the right way.** The corner arrows at the top of the screen were reversed, the arrows along the racing line pointed backwards, and the roadside chevron boards were wrong on left-hand bends.

## What changed in 1.3

A second graphics update, for the Mac app and the browser version. Handling, sounds and rumble are unchanged.

- **Sunlight everywhere:** direct sun, moonlight and shadows now reach all six destinations. Before, only the Riviera had them.
- **Cars:** smoother noses, bumpers, windows and shut lines, wheel arches that fit the tyres, thinner splitters and skirts, and lamps set behind their covers.
- **Reflections:** paint and glass mirror a skyline that suits the place: trees and hills, dunes, or Tokyo's towers and neon.
- **Sky:** sharper, softer clouds with clearer blue in dry weather, and the aurora is easier to see over Iceland.
- **Night:** more light from the city, moon and sky, and deeper red tail lamps, and headlamps that fade out softly instead of ending in a hard line.
- **Scenery:** fewer road cracks, more natural leaves and turf, cleaner villa walls.
- **Browser version:** no more thin dark dashes along distant outlines, glossy paint, neon and headlamp reflections in wet roads, natural contrast, smoother edges, and a sharper picture when the computer has power to spare.

## What changed in 1.2

A graphics update. Handling, sounds and rumble are unchanged.

- **Buildings:** Tokyo's towers have rounded corners, set-back windows, balconies, rooftop plant, shopfronts and lit signs. The villas, chalets and Japanese houses are full 3D models with tiled roofs, shutters and eaves.
- **Mountains:** the distant ranges have ridges, gullies, forest and snow, in place of smooth slopes.
- **Trees, rocks and verges:** more detailed trees and boulders up close, bushes and stones beside the road, and real grass blades and wild flowers.
- **Cars:** rebuilt tails, lamps, exhausts, wings and diffusers, visible headlamp interiors, and correct road reflections on the lower body.
- **Road and light:** worn painted kerbs, cleaner clouds, smoother dunes, and brighter Tokyo streets at night.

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

## Browser version

A lighter copy that runs in a web browser (WebGL 2), split into files under 10 MB for hosts such as Netlify. It needs the Godot web export templates.

```bash
tools/web_build.sh /tmp/apex-web-work
```

Output: `dist/apex-web/` and `dist/apex-web-netlify.zip`. To get a preview image when the link is shared, build with the site address:

```bash
SITE=https://your-site.netlify.app/ tools/web_build.sh /tmp/apex-web-work
```

`web/thumbnail.jpg` is the cover picture and link preview.
