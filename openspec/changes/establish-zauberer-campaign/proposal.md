# Zauberer campaign proposal

## Why

The promise of Zauberer is that a player can discover a law of magic and put it to work. Keeping a cold tower warm gives that promise an immediate test. The same habits of measuring, reasoning and making instruments should eventually let a mage open a way into Hell, protect a kingdom, publish a discovery or take a throne.

## What Changes

- Begin in the top-floor bedchamber on a winter morning. An interaction with a keepsake establishes the mage's vow. Only then generate the history, people, factions, laws of magic and village visible from the window.
- Give each exact magical effect one learnable procedure per campaign. Related effects can belong to different arts when their parameters differ. A cast works immediately on a visible target and lasts briefly. A long ritual can reach farther and endure. Players select known words, gestures and focus patterns in the UI and physically supply ingredients in order.
- Make the tower a working home. Fuel, cook, drink, study and repair there. Take excursions for instruments, specimens and testimony. Let inventions take over jobs that used to interrupt a day's research.
- Give AI rivals projects, materials and motives of their own. They advance when the player spends game time. Scarce supplies and lasting injuries make a second attempt costly. Death ends that campaign. The next mage establishes a new vow and receives a newly generated world. All six endpoint realms influence the human world. A surviving mage can keep playing after fulfilling their vow.
- Ship the same first-person game on desktop, mobile web and WebXR with external Lua, art and sound. Publish the first playable milestone to the project's GitHub Pages site from `main`.

## Capabilities

### New Capabilities

- `campaign-origins` covers the pre-generation vow, world identity, rivals and personal victory.
- `experimental-magic` covers stable effects, generated procedures, practical performance and building instruments.
- `tower-life` covers the winter opening, physical processes, personal needs and labour-saving inventions.
- `world-discovery` covers geography, the three axes, expeditions and the distribution and recording of knowledge.
- `runtime-delivery` covers the engine boundary, editable content, controls, saves, testing, licensing and publication.

### Modified Capabilities

This is the first proposal in the game repository.

## Impact

Use the existing C11 engine, SDL3, OpenGL, WebGL2, Lua runtime, spatial checks and headless runner. Zauberer owns its campaign generator, simulation rules, art, controls for manipulating objects, game-level coverage measurements and single-game Pages packaging. This review delivers the design, behaviour specifications and implementation plan. The first playable milestone carries the game build and Pages deployment.
