# Once around

A motionless ball of dust whose shadow plays a film of one life in 48 pictures.
Open `index.html` in any browser with WebGL 2.

- `src/film.js` draws the 48 silhouettes from one small walking skeleton
- `src/carve.js` carves the ball, and finds good angles for typed words
- `src/path.json` holds the 48 orientations of the ball, found by a long offline search
- `src/main.js`, `src/page.html` are the room, the controls and the music box

`node build.mjs` puts `src/` together into `index.html`.
