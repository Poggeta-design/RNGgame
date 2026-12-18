# Luckforge 2.0

An idle roll-for-rarity game for PC, built with **Godot 4.8** (GDScript, GL Compatibility renderer).

## Play

- **Windows:** run `Luckforge.exe`. No install needed. Progress saves automatically.
- **From source:** open the folder in Godot 4.8 and press F5.

## Project layout

```
scripts/core/n.gd         Big-number helpers (amounts are stored as log10)
scripts/core/defs.gd      All content and tuning
scripts/core/game.gd      Rules, state, saving and offline progress (no UI)
scripts/core/audio.gd     Sound effects and music
scripts/ui/               Screens, widgets and effects, built in code
shaders/                  Background and rarity text shaders
assets/                   Fonts, Twemoji icons, generated sound and music
tools/sim.gd              Headless balance simulator: godot --headless -s tools/sim.gd -- <hours> <seed> <clicks/s>
tools/soak.gd             Drives the real UI through every system to catch runtime errors
tools/shot.gd             Screenshot harness (run under xvfb)
tools/gen_audio.py        Regenerates every sound effect and both music tracks
```

## Credits

- Icons: [Twemoji](https://github.com/jdecked/twemoji) by Twitter and contributors, CC-BY 4.0 (see `assets/icons/LICENSE-Twemoji-CC-BY-4.0.txt`).
- Fonts: Cinzel and Outfit (SIL Open Font License 1.1), DejaVu Sans.
- Sound and music are synthesised by `tools/gen_audio.py`.
