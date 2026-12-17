# Luckforge

An idle incremental for PC where every roll is a gamble. Roll for rarities, unlock modifiers that can all trigger on the same roll, chain them into huge combos, and push through three prestige layers toward the Infinite tier.

Built with **Godot 4.8** (GDScript, GL Compatibility renderer). Working title, easy to rename in `project.godot`.

## Play

- **Windows:** download `Luckforge.exe` from the latest build (Actions tab → newest run → `Luckforge-windows` artifact) and run it. No install needed.
- **From source:** open the folder in Godot 4.8 and press F5.

Controls: click the orb or press **Space** to roll. In the tree: drag to pan, mouse wheel to zoom, click to buy, Shift+click to buy max, right-click to recenter.

The game autosaves every 30 seconds and on exit, and gives offline earnings when you come back.

## What's in the game

| System | How it works |
| --- | --- |
| Rarities | 12 tiers from Common to Infinite. Luck shifts the odds; each tier pays x4 the last. |
| Modifiers | 18 modifiers in 6 tags (Nature, Gold, Fire, Chaos, Arcane, Cosmic). Each rolls its own trigger chance every roll, so any number can fire at once. Multipliers, tier bumps, rerolls, echoes, chains, a charging battery, wild cards and more. |
| Combos | More modifiers on one roll = bigger combo bonus (DOUBLE up to BEYOND). Same-tag pairs give synergies like WILDFIRE and GOLD RUSH; 4+ tags at once is PRISM. A streak bonus builds while modifiers keep firing. |
| Upgrade trees | Four pannable node trees (~110 nodes): the main tree (Coins and Shards), then Fortune, Fate and Destiny trees. Includes keystones with trade-offs and hidden nodes revealed by milestones. |
| Automation | Auto-roll, auto-buy, auto-play for cards, auto Cash Out. |
| Cards (layer 1) | Every N rolls a poker hand is dealt. Hold and draw once; the hand gives a timed Coin multiplier. |
| Slots (layer 2) | A free-spinning slot machine. Three of a kind gives buffs, Supernova rolls, Shards or the 777 jackpot. |
| Wheel (layer 3) | You choose what each segment gives; each landing adds a stack for the rest of the run. |
| Prestige | Cash Out → Fortune, Ascend → Fate, Transcend → Destiny. Each wipes more and unlocks a new luck mechanic. |

## Project layout

```
scripts/core/n.gd        Big-number helpers (all amounts are stored as log10)
scripts/core/data.gd     All content: rarities, modifiers, trees, slots, wheel
scripts/core/game.gd     Game rules and state (no UI), saving, offline progress
scripts/core/sfx.gd      Sound player
scripts/ui/*.gd          Screens and effects, built in code
shaders/background.gdshader  Animated nebula and synthwave grid
tools/sim.gd             Headless balance simulator
tools/shot.gd            Screenshot harness
tools/gen_sfx.py         Regenerates the synth sound effects
```

To add content, edit `scripts/core/data.gd`. Upgrade costs scale automatically unless a node sets its own growth.

## Balance simulator

Plays the game with a greedy strategy and prints milestones:

```
godot --headless -s tools/sim.gd -- 6 1     # 6 simulated hours, seed 1
```

Current pacing with that strategy: first Cash Out ~9 min, first Ascend ~40 min, first Transcend ~2 h, first Infinite roll ~2 h, then a long Destiny endgame.

## Build the Windows exe yourself

Install the Godot 4.8 export templates, then:

```
godot --headless --export-release "Windows Desktop" build/Luckforge.exe
```

## Credits

Fonts: Oxanium and Exo 2 (SIL Open Font License), DejaVu Sans. Sound effects are synthesized by `tools/gen_sfx.py`.

Space features: constellations (named modifier combos), star systems chosen on each Ascend, random space events, and a Codex of discoveries.
