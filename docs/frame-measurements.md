# Frame measurements

The reference desktop is an Intel Core i5-1135G7 with Iris Xe, driving a 1280 × 720 window at 60 Hz. The mobile reference is a Pixel 7 running Chrome with a 30 fps target. The headset reference is a Quest 3 in its browser at 90 Hz, with an 11.1 ms eye-pair budget. These are qualification targets. Measurements on those three physical devices are pending.

## Seed 42

In the first benchmark build, `8010942`, a mage walked to the tower bench, bridge, village and winter bank, then travelled to each of the six frontier thresholds. Every reference starts from an ordinary campaign checkpoint with a saved camera. At 640 × 400 the bank had the most outdoor draw batches. The bank had 59 batches, the bridge 24, the village 17 and the populated tower 25. The tower still took longer to shade.

The native probe ran the game update, rendered the scene and native HUD, and swapped an SDL window through Mesa llvmpipe (LLVM 19.1.7). The table gives median and 95th-percentile frame time over 72 frames following 12 warm-up frames, with swap interval zero. The revised loose forward shader skips sources that emit zero light, fragments beyond the source radius and back-facing diffuse/specular evaluations.

| Native view | Raster | Prior p50 / p95 | Revised p50 / p95 |
| --- | --- | --- | --- |
| Tower | 960 × 600 | 49.4 / 58.6 ms | 43.7 / 49.5 ms |
| Tower | 640 × 400 | 31.8 / 37.6 ms | 29.7 / 32.7 ms |
| Winter bank | 960 × 600 | 29.0 / 32.7 ms | 27.9 / 32.4 ms |
| Winter bank | 640 × 400 | 19.7 / 25.9 ms | 16.3 / 21.3 ms |

Chromium 156 used ANGLE SwiftShader. Its previous SDL window rendered the full CSS viewport and multiplied it by device pixel density. The new flat view budgets up to 260,000 world pixels, preserves the viewport aspect, presents the world with nearest-neighbour scaling and keeps type at CSS resolution. The samples below measured actual animation-frame intervals over 60 frames after warm-up, at device scale factor one to compare equal conditions. Timing varies with the browser compositor and host load.

| WebGL view | CSS viewport | Revised world raster | Prior p50 / p95 | Revised p50 / p95 |
| --- | --- | --- | --- | --- |
| Tower | 960 × 600 | 528 × 330 | 400.0 / 766.6 ms | 150.1 / 183.3 ms |
| Winter bank | 960 × 600 | 528 × 330 | 199.9 / 216.7 ms | 83.4 / 100.0 ms |
| Tower | 390 × 844 | 194 × 420 | 249.9 / 283.4 ms | 83.3 / 149.9 ms |
| Winter bank | 390 × 844 | 194 × 420 | 100.1 / 149.9 ms | 50.0 / 83.3 ms |

The mobile test also rotates an open journal to 844 × 390 and back. At device scale factor three, a separate test taps through both receiver positions and counts the actual enamel marks with the control panel open. The same test checks the desktop panel. Immersive frames use the headset's supplied stereo viewports. The XR recovery test rotates the flat viewport during a session, reads both eyes, exits, and checks the flat drawing buffer again.

## Cold tower entry

In build `dc75a3d`, a browser entering the bedchamber staged 13,521,439 of the 25,994,803 bytes of editable game files. The 59 optional realm models account for the remaining 12,473,364 bytes. Buying passage to the Cinder Tollhouse first requests seven models. Resuming a rescue in the deepest circle requests eleven, including the four named travellers. Returning to the tower with a rescued relative needs their figure alone.

Chromium 156 opened three pairs of fresh profiles on a 390 × 844 touch viewport at device scale factor three. The tests served the same uncompressed game directory over HTTP and disabled the browser cache. The emulated link allowed 16 Mbit/s down and 4 Mbit/s up at 60 ms latency. Each trial ended when the game had rendered its interface and released the opening controls. The table includes the scripts, font and WebAssembly resources recorded by the browser.

| Startup measure | All realm models at entry | Realm models on arrival |
| --- | ---: | ---: |
| Resource requests | 350 | 291 |
| Encoded resource bodies | 27,939,519 B | 15,468,801 B |
| Median time to opening controls | 15.71 s | 9.49 s |
| Range over three cold starts | 15.69–16.24 s | 9.40–9.62 s |

A separate journey test interrupts a paid expedition during model transfer and exercises both an HTTP failure and a damaged glTF. Chromium, Firefox and WebKit restored the same 5,200 m arrival after retry and after navigating away during transfer. Chromium also rendered the recovered floor in both simulated headset eyes. This tests interruption and software rendering. Reference-device measurements are still open.

### The first WebGL allocation

On a 390 × 844 touch viewport at pixel ratio three, the browser initially allocated a 1170 × 2532 drawing buffer before the flat-view budget took effect. SDL reads the canvas’s CSS dimensions while it creates the window. Supplying the logical raster during that call changes the very first allocation to 195 × 420 pixels. The canvas then fills the phone and the interface uses the full CSS viewport.

The startup test loses the actual GL context during shader compilation. One loss opens a fresh renderer. A second consecutive loss presents a retry control. The test also disables WebGL, reenables it, and opens the same 5,136 kJ tile. Browser navigation releases the old renderer after checkpointing the mage.

At 960 × 620, Chromium 156 made 33 WebGL extension requests while opening the tower and WebKit 26.5 made 35. Emscripten enabled its default extension list during context creation. With that option disabled, Chromium, Firefox and WebKit each requested two floating-point colour-buffer formats and opened at 528 × 341. In a WebKit trial where requesting the unused polygon mode reset the graphics context, the earlier build lost two contexts and displayed Retry. The revised build rendered the tower and accepted the first interaction on its first attempt.

An instrumented reload in Chromium recorded one forced WebGL context loss as the old document was discarded. The revised client leaves that disposal to the browser. Chromium, Firefox and WebKit each recorded zero forced losses on ordinary reload and recovered the saved campaign. When a page enters the browser’s history cache it still checkpoints and explicitly releases its renderer.

In a macOS WebKit run, two successive contexts reported a 0 × 0 drawing buffer at creation. The game now waits for a visible frame at its chosen canvas size before opening WebGL. On a simulated 2.1-second device outage, the empty buffer was followed by a 195 × 420 buffer. Chromium, Firefox and WebKit also reopened the charged worktable at revision 12 when a lost rendering context received no restoration event. A second uninterrupted loss presented the manual retry control.

A subsequent macOS portrait run lost the surface during two openings, 139 ms and 131 ms after context creation. A regression test now asks the driver to restore the original drawing buffer while the page is still loading. The prior host attempted six shader compilations on the lost context and loaded a second document. In Chromium 156 and WebKit 26.5 the revised host waited for the original surface to reach 195 × 420, compiled zero shaders on the lost context and reopened the same charged tile in the first document.

The recovery suite starts each independent fixture in its own browser process. Its history test still changes save ownership between two open tabs, uses the browser’s Back command and recovers from graphics loss inside that same process.

The terrain suite also starts a fresh browser for each independent scenario. The interrupted-download cases keep the reload and retry in the same browser so the checkpoint and any pending request carry through the test.

## The high tower and parish bridge

With the higher tower and the extended parish road, the bridge had the most draw batches of the exterior views sampled. At the same 640 × 400 raster, the tower had 18 batches and 15 visible mesh items, the bridge 36 and 70, the parish centre 29 and 60, and the bank 19 and 56. Visibility comes from the engine's accepted level-of-detail counters. The engine counts objects in other pockets separately during its opaque and translucent passes.

In a 72-frame Mesa llvmpipe run at 1280 × 720, frame p50 and p95 were 54.6 and 67.2 ms at the tower and 33.3 and 38.8 ms at the bridge. At 960 × 600 they were 38.1 and 51.1 ms at the tower and 25.7 and 30.3 ms at the bridge. These are software rendering measurements. The live game's `?frames=1` control records flat and immersive animation intervals on physical devices. [Physical-device protocol](release-qualification.md#collect-frame-times)

With Chromium and SwiftShader, the landscape view used a 528 × 330 raster and the portrait touch view used 195 × 420 at pixel ratio three. In 40 measured frames, tower and bridge p95 were 183.3 and 83.4 ms in landscape, and 100.0 and 183.3 ms in portrait. The portrait render target returned to 195 × 420 after rotation with the journal open. These runs measure the cloud software renderer and the viewport transition. They leave the device frame budgets for physical qualification.

### Point-to-floor movement

The WebXR test held the controller forward with a stationary head, captured both eye buffers, cancelled the aim, and compared the three frames. At a simulated seated eye height of 1.22 m the tower ring changed 178 left-eye pixels and 181 right-eye pixels. On the winter road the landing would have fallen beneath the packed snow, which stands 41 mm above the valley base. The marker now clears that surface. A 1.50 m step took 1.50 campaign seconds inside and 6.00 seconds outdoors. The test reopens each saved position in a fresh application. On the road to Heaven, a step that rose 59 mm covered 1.442 m along the ground and took 5.768 s. The same sloping path now advances the clock equally for walking and headset travel. [Stereo views of the yard and spiral](headset-steps.jpg)

## The Hall of Measures

In Order, neighbouring aqueduct arches share a stone pier. The landscape mesh stored many of these piers twice. Joining coincident vertices and removing triangles with identical winding, normals and texture coordinates reduced the loose model from 1,304,996 to 1,009,320 bytes. A player entering the hall downloads 295,676 fewer bytes of model data.

![View down the stone causeway between the two aqueduct arcades in Order](order-aqueduct.jpg)

| Landscape geometry | Original | Revised |
| --- | ---: | ---: |
| Vertices | 36,243 | 28,263 |
| Triangles per pass | 24,036 | 17,316 |
| Triangles across two eyes and one shadow map | 72,108 | 51,948 |

The expedition test follows the council vow to Order and reopens the saved campaign in Chromium. It compares the downloaded model with the packaged file and identifies its index buffer in the WebGL calls for each 288 × 288 eye and the shared 1024 × 1024 shadow map. Three native OpenGL views from the causeway and the two arcades matched pixel for pixel at 960 × 600 when played back with the same recorded frame times.

Four 72-frame native trials used the original, revised, revised and original models in sequence. At 640 × 400 on Mesa llvmpipe, the original trials had median full-frame times of 19.66 and 18.96 ms. The revised trials measured 18.71 and 18.63 ms. The corresponding 95th percentiles were 24.26 and 24.19 ms for the original and 22.01 and 22.15 ms for the revision. The physical reference devices still need their own measurements.

## Great Tower preview

The native probe rendered the working ritual floor, the stillhouse after the condenser was fitted, and the generated market town. Each scene started from a saved journey and ran at 640 × 400 for 72 measured frames after twelve warm-up frames. The renderer was Mesa llvmpipe on LLVM 19.1.7. Physical reference-device results remain open.

| Scene | Draw batches | p50 | p95 |
| --- | ---: | ---: | ---: |
| Great ritual hall | 58 | 14.08 ms | 31.68 ms |
| Stillhouse | 39 | 18.92 ms | 43.00 ms |
| Market town | 43 | 11.97 ms | 31.74 ms |

## Reproduce

Use a packaged native game and the bench checkpoint exported by the campaign test. The native measurement needs a working OpenGL display. The browser measurement needs Playwright, Chromium and the staged WebAssembly distribution. The coverage and browser jobs retain machine-readable results with the build.

```sh
python3 tests/profile_sites.py --game package/zauberer --save build/qa-bench --out build/profile-scenes
python3 tests/frame_profile.py --probe build/tests/za_host_tests --distribution package --sites build/profile-scenes --out native-frames.json
python3 tests/browser_frames.py --dist dist/zauberer --sites build/profile-scenes --touch-density 3 --dense-site bridge --out browser-frames.json
python3 tests/browser_gauge.py --dist dist/zauberer --save build/qa-bench --out receiver-views
python3 tests/browser_terrain.py --dist dist/zauberer --sites build/profile-scenes --out realm-transfers.json
python3 tests/browser_aqueduct.py --dist dist/zauberer --out order-aqueduct.json
python3 tests/startup_profile.py --dist dist/zauberer --pairs 3 --out tower-startup.json
python3 tests/browser_history.py --dist dist/zauberer --browser chromium --save build/qa-bench --out graphics-recovery.json
```

A later high-density phone rotation exposed a delayed SDL resize. Its 844 × 390 CSS viewport acquired a 2532 × 1170 backing buffer after the first fitting callback. The browser now observes changes to the canvas backing dimensions and asks SDL to restore the flat render target after that event. The rotation regression deliberately applies the delayed SDL size. The restored render targets measured 195 × 420 in portrait and 585 × 270 in landscape at a device pixel ratio of three.

On Chromium 158, one Silverplate release run spent enough time at that provisional size to miss its rotation check. The WebAssembly host now turns off SDL's automatic viewport resizing. The browser supplies the fitted raster through the existing programmatic resize and still observes backing changes for recovery. The receiver test records every canvas size while rotating to landscape and back, and checks the scale, controls and pixel budget in both orientations. [Rotation and receiver test](../tests/browser_gauge.py)

WebKit 26.5 exposed a separate rotation issue in the HTML survey. Returning to 390 × 844 left its Back button 472.5 CSS pixels from the left edge of the screen. The HUD now sizes its panels against the measured game surface. The same passage places the button’s right edge at 361.3 pixels and the next tap closes the map. The Chromium receiver test still resolves 13 graduations on the desktop, phone and rotated phone.
