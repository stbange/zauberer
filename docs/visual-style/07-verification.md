# Silverplate verification

The playable Silverplate asset set uses the grade, scene treatments and neutral interface in the [visual guide](03-style-guide.md). The comparisons below use the same saved viewpoints as the original baseline. The projected world raster is 528 × 330 on the desktop screenshots. The portrait screenshots use 195 × 420 with the interface at 390 × 844 CSS pixels. Site evidence is from Linux Chromium with WebGL 2, ANGLE SwiftShader and real game state. [Baseline](01-discovery.md) · [Reproduction](#reproduction) · [OpenSpec tasks](../../openspec/changes/adopt-silverplate/tasks.md)

## Matched game frames

| Scene | Original | Silverplate | Observation |
| --- | --- | --- | --- |
| High window | [View](baseline/window-desktop.png) | [View](after/window-desktop.png) | The sill, river and ridges span darker and brighter values. The parish is still tiny at 2.758 km and individual roofs are sub-pixel at this raster. The group and its atmosphere sit on the projected valley bank. |
| Stillhouse | [View](baseline/stillhouse-desktop.png) | [View](after/stillhouse-desktop.png) | Lower-contrast masonry leaves room for the copper still and the brighter rims of the receivers. The scale marks and the visible liquid can be read. |
| Quarry | [View](baseline/quarry-desktop.png) | [View](after/quarry-desktop.png) | The fox's muzzle, tail and ears read as dark stone. The tall left fir reaches the ground. Nearby road, snow and yard surfaces retain their values. |
| Vow | [View](baseline/vow-desktop.png) | [View](after/vow-desktop.png) | The price, selected line and acceptance action have separate visual emphasis. The room remains visible alongside the panel. |
| Portrait touch | [Vow](baseline/vow-touch.png) · [Bench](baseline/stillhouse-touch.png) | [Vow](after/vow-touch.png) · [Bench](after/stillhouse-touch.png) | The pre-world actions, Inspect button and movement controls remain visible. |
| WebXR vow | — | [Both rendered eyes](after/vow-stereo.png) | The page, title and controls are drawn in both eye buffers. The controller commits the same selected action. |

[Six realm arrivals](after/realms.jpg) · [Eight biome samples](after/biomes.jpg) · [Chalk, binding and weather](after/working-states.jpg) · [Enamel receiver on touch](after/receiver-phone.png) · [Native hearth](after/hearth-native.png) · [Native optical and window checks](after/native-instruments.jpg)

## Contract audit

The scores describe the inspected software samples. A 3 describes full conformance in those samples. A 2 records a visible minor limitation alongside a passing check. Device and subjective approval are open separately.

| Rule | Score | Evidence and verdict |
| --- | ---: | --- |
| SP-01 · Rendering | 3 | Same world raster and existing tone map and ordered dither. The shared arithmetic grade adds zero fullscreen passes. Both eye buffers render and native optics pass. Pass in sampled paths. |
| SP-02 · Geometry | 3 | Quarry screenshot shows a grounded spruce silhouette and recognizable fox body. Tower walking, doors and stair landings complete in the gameplay tour. Pass. [Quarry](after/quarry-desktop.png) |
| SP-03 · World | 2 | Ridge and river layering, world positions, six realm silhouettes and the eight terrain surfaces sampled. Distinct textures remain predominantly a near-ground feature at the low raster. Distant homes read as a small cluster. Pass with limited distant detail. [Biomes](after/biomes.jpg) · [Realms](after/realms.jpg) |
| SP-04 · Architecture | 3 | Stillhouse masonry, tower window, hall and tour retain visible shapes and functional placement. Native and bundled browser restoration agree. Pass. [Stillhouse](after/stillhouse-desktop.png) |
| SP-05 · Characters | 3 | The rival and fox are separate shapes in the bound stage and the quarry still. The field art fixture verifies the same material path for a summoned fox. Pass. [Binding and states](after/working-states.jpg) |
| SP-06 · Objects | 3 | The receiver shows 13–14 divisions on desktop and touch. Against the ebonised wood, the ivory bridge travels 193 screen pixels for its 240 mm move. The ink lens enlarges the 5 mm scale by 2.45×. Native and WebAssembly apparatus and artifact journeys produce matching outcomes. Pass. [Receiver](after/receiver-phone.png) · [Instrument check](../../tests/browser_gauge.py) |
| SP-07 · Lighting | 3 | Local furniture occlusion darkens 66,588 floor pixels in the sampled opening. The native lit hearth changes 231,116 pixels by at least the original test threshold. An actual lunar disc, moonlit snow and star sight pass the native optical checks. Pass. [Native hearth](after/hearth-native.png) · [Shadow test](../../tests/browser_tower_lights.py) |
| SP-08 · Motion | 3 | The original movement, casting actions, targeting and simulation time are exercised through the tower, field and XR journeys. The grade and dither have no animation clock. Pass in software controls. |
| SP-09 · Effects | 3 | Live chalk and binding use their existing tones, forms and direction. Snow and fog affect the same field state. Glowing realms remain coloured and the polarimeter retains all four extinctions and a fixed reference reading. Pass. [Chalk, binding and weather](after/working-states.jpg) |
| SP-10 · Camera | 3 | Matched saves retain yaw, pitch and the high window and stillhouse positions. The simulated headset changes pose in both eyes and completes a tower tour. Pass in software. [Timed poses](after/measurements.json) |
| SP-11 · Interface | 3 | The native, flat web and immersive panels and both maps use the selected palette. Desktop, native and touch paths retain existing action placement. The headset folio was rendered in both eyes. Pass. [Vow](after/vow-desktop.png) · [Vow in stereo](after/vow-stereo.png) |
| SP-12 · Readability | 3 | Nominal text contrast is 13.33:1 on the solid panel and 8.45:1 on a selected option. The selected plate has an inset rule and physical focus has an outline. The map's ink-to-paper contrast is 9.97:1. Scale, statuses and active choices are observable in the instrument and menu tests. Pass. |
| SP-13 · Pipeline | 3 | The same reproducible art and shader files are loose in the staged 395-file browser distribution and installed native game. MIT code and CC BY 4.0 asset credits accompany the distributions. Pass. [Art source](../../tools/make_silverplate_art.py) · [Credits](../../game/assets/ART-CREDITS.md) |
| SP-14 · Platforms | — | Native OpenGL, WebGL desktop and touch, and real WebGL rendering in four simulated WebXR configurations are locally exercised. The main-branch workflow tracks Windows, Linux, macOS, browser engines and public Pages. Physical frame and comfort measurements remain open. [Qualification protocol](../release-qualification.md) |

## Tests and measurements

- First-party unit coverage passed at 98.73% C and 95.60% Lua. All five OpenSpec changes pass strict validation.
- Native and WebAssembly expansion outcomes match across two world seeds and all four vows. The normal journeys cover experiments, stair traversal, story outcomes, a quarry bind, a field fireball and reload. The optional lamplighter pack still alters its external script effect and restores the charged lamp. [Campaign test](../../tests/test_expansion.py) · [Field magic test](../../tests/test_field_magic.py)
- The grade reuses the final post draw. The village adds an instanced yard and a shared plume sprite batch. The fox uses a single art mesh. Browser timings use interleaved original and Silverplate scenes under the same software renderer. Frame intervals fluctuate with cloud scheduling. [Raw baseline](baseline/measurements.json) · [New timing data](after/measurements.json)
- The browser owns the fitted raster during phone rotation. The receiver regression checks the backing allocation, scale divisions and touch action in portrait, landscape and restored portrait. [Rotation fixture](../../tests/browser_gauge.py) · [Measurement notes](../frame-measurements.md)

| Scene and input | Paired original p50 / p95 | Silverplate p50 / p95 | Median draws |
| --- | ---: | ---: | ---: |
| Vow · desktop | 166.6 / 300.0 ms | 166.6 / 200.0 ms | 61 → 61 |
| Vow · touch | 83.3 / 100.0 ms | 83.3 / 100.1 ms | 49 → 49 |
| Window · desktop | 83.3 / 150.0 ms | 83.3 / 166.6 ms | 14 → 16 |
| Stillhouse · desktop | 66.7 / 133.2 ms | 66.7 / 83.4 ms | 39 → 40 |
| Stillhouse · touch | 33.4 / 50.1 ms | 33.4 / 50.0 ms | 33 → 34 |
| Quarry · desktop | 50.0 / 66.7 ms | 50.0 / 100.0 ms | 49 → 46 |

## Reproduction

Build and install the native game and stage the browser build with the existing [README commands](../../README.md#build-and-run). Install Playwright with Chromium and Pillow through the normal testing environment. Then run the same fixtures.

```sh
python3 tools/make_silverplate_art.py
python3 tests/reference_silverplate.py --game build/zauberer --dist dist/zauberer --out artifacts/silverplate --extended
python3 tests/browser_tower_lights.py --dist dist/zauberer --screenshots artifacts/silverplate
python3 tests/test_immersive.py --dist dist/zauberer --report artifacts/silverplate/xr.json
```

The extended fixture uses seed 493 for the biome samples, realm entries, tower and quarry. It opens the vow in an empty browser context and renders both eye buffers through a simulated headset. Broader seed and platform limits are listed in the [visual baseline](01-discovery.md). Human approval of the played appearance and physical Iris Xe, Pixel 7 and Quest 3 measurements remain open.
