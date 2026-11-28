# Zauberer implementation plan

The first public build covers one morning in the tower. The next major checkpoint follows an entire research expedition, from noticing a missing instrument to putting a discovery to work back home.

| Milestone | Depends on | Playable exit |
| --- | --- | --- |
| M0 · Engine and test foundation | Reviewed design | The same external script and 3D object load in native, web and headless hosts. |
| M1 · The Winter Morning | M0 | From a fresh launch, choose a vow, reveal the village, light the hearth, cook, drink, discover heat magic, save and resume. Publish this slice to Pages. |
| M2 · The laboratory | M1 | Perform a multi-pass distillation, compose a spell and diagnose a misaligned ritual in first person. |
| M3 · The Borrowed Still | M2 | Find an instrument or clue on an excursion, return, prove a hypothesis and keep the tower warm overnight. |
| M4 · A working mage's tower | M3 | Grow a specimen, summon a helper, enchant a component, build a hybrid machine and automate household work. |
| M5 · Provinces and rivals | M3, with M4 apparatus available in integration | Travel into measurable danger, see a rival act during the journey and return with consequences that survive saving. |
| M6 · Realms and vows | M4 and M5 | Visit all six endpoint realms across campaign fixtures, finish every kind of vow, continue after victory and start fresh after death. |
| M7 · Release qualification | M6 | A clean desktop install and the live Pages URL pass the same campaign acceptance tests. |

## 1. M0 · Establish the runtime and evidence

- [x] 1.1 Add the `stbange/engine` main-tracking Git submodule at `engine/` on the game's `main`. Record the exact upstream SHA used. A fresh recursive clone must configure successfully. The revision inspected for this plan is `9778deff69148bd411b95c536c92f76e056e194d`.
- [x] 1.2 Create the CMake C11 host linked to `engine::core` and a minimal external `game/game.json`, scene, Lua entry and credited sample asset. Run from an unrelated working directory and verify the game locates its folders beside the executable.
- [x] 1.3 Prove external module loading using the engine VFS and sandbox execution, with an ordered manifest available to both native and WASM. Edit the second Lua module, texture and sound in an unpacked distribution and verify the change after restart with an identical executable or WASM checksum.
- [x] 1.4 Bind pick up, place, inspect, adjust, pour and confirm to a common action representation. Replay a short sequence in the headless host, windowed native host and a touch viewport. Compare target IDs, amounts and order.
- [x] 1.5 Establish CTest and the C coverage baseline using gcov/lcov or LLVM equivalents. Run Lua 5.1 unit tests with executable-line collection across all game modules. Inventory every first-party executable C and Lua source, count untouched executable lines as misses and fail for missing files, empty groups or either group below 95%. Demonstrate failure with an uncovered fixture and retain per-file reports.
- [x] 1.6 Add CI on `main` for strict OpenSpec validation, Windows/Linux/macOS CMake builds and tests, an Emscripten WebGL2 build, headless gameplay, and touch/XR input checks. Verify the engine's own tests and coverage separately at the chosen pin. Stage web output beneath a local `/zauberer/` subpath and check that each referenced file loads.
- [x] 1.7 Establish original code and art credits in packaging. Verify a test package contains the MIT code license, the CC BY 4.0 art notice, creator/source/license/change information for the sample and the upstream notices it redistributes.

## 2. M1 · The Winter Morning and first public build

- [x] 2.1 Author the fixed, frosted bedchamber and keepsakes. Implement the choice, revision and acceptance of a motive. Instrument the generator and assert zero campaign-generation calls before confirmation, including after a changed answer, and one generation after confirmation.
- [x] 2.2 Generate the initial history fragment, relevant person, faction, landmark and village view from the accepted vow and seed. Compare two vow fixtures using the same base seed, then reproduce one fixture in a fresh process. The village seen from the high window must be the one on that campaign's map.
- [x] 2.3 Build the first-person tower from scaled meshes, voxel snow and terrain, sprites, directional winter light and shadows, an emissive hearth with local light, smoke, liquid levels and distance fog. Save daytime, firelit and extinguished visual reference captures. Check legibility of the window view and nearest vessel mark.
- [x] 2.4 Model fuel, drafts, room and pot temperature, water phase, cooking, hunger and thirst. Test the reference kettle, depletion, cooling and the actual breakfast interactions. Ensure finite supplies and elapsed time survive leaving and returning to the room.
- [x] 2.5 Implement the first effect family with exact parameter keys and one generated procedure per key. Supply one in-room discoverable experiment. On contrasting seeded fixtures, compare discovered ingredients or steps and assert that each exact effect has one valid procedure. Check the recorded physical result and supply consumed.
- [x] 2.6 Implement typed inventory, versioned living checkpoints, lasting injury and terminal campaign records. Test a scald that persists after sleep, a lethal exposure, a torn living save, a stale writer and a new mage after death. Assert that an old checkpoint cannot revive the dead mage.
- [ ] 2.7 Use the single-game browser shell, automatically enable touch controls on mobile and mount persistent storage at the actual game save path. Test first load, touch-only handling, a fresh-tab resume after saving, XR session entry/exit and flat play when immersive XR is unavailable. Select reference devices, record frame times and tune room scale and controller reach on a headset.
- [x] 2.8 Add a deterministic game test that drives normal input to form the vow, look out, light the fire, cook, drink, perform the starter experiment and resume it from a checkpoint. Assert on state, readings and journal evidence. Retain the seed, actions and frame of any failure.
- [ ] 2.9 Enable GitHub Pages with GitHub Actions as its source. From a passing `main` commit upload the single-game artifact with `actions/upload-pages-artifact` and deploy using `actions/deploy-pages`. Verify HTTPS, WASM, loose assets and a working interaction at the live project subpath before updating the README's top link label to “Play Zauberer”.

## 3. M2 · Make three arts work at the bench

- [x] 3.1 Implement quality-graded lots, concentration, vessel capacity, tool connections, heat transfer, phase change, fractional collection, shaking, mixing and redistillation. Test quantity and energy balance, spills and residue. Restart from midway through a second pass and compare with an uninterrupted trial.
- [x] 3.2 Build the physical balance, still, condenser, receiving flasks and controls. Run two batches with one changed variable, then a pair with reversed addition order. Require visible or audible evidence, different readings and corresponding entries in the notebook.
- [x] 3.3 Implement the casting UI. Offer **all known alternatives** for words, gestures and focus patterns, let the player interleave actual ingredients, reorder selections and release at a visible target. Complete a cast by mouse-only, touch-only, keyboard-only and XR pointer. Assert that an occluder, wrong order or missing component prevents the intended effect, and test immediate onset and short expiry.
- [x] 3.4 Implement circle geometry, directed glyphs, sockets, connections, facing and optional compass or star alignment. Translate and rotate a relative circle, reflect a chiral one, break an arc and repair it. For a long ritual, measure preparation, reach, duration and upkeep at a distant attuned target.
- [x] 3.5 Generate recipes from compatible arts under the one-procedure rule. Normalise units and test collisions across disciplines and mods. Demonstrate distinct contact, sight-limited and distant sustained outcomes, each with one procedure per world. Use a reference seed pair to prove that an exact effect compatible with two arts can acquire a different art and recipe in a new world. Two manuscripts describing the effect within one world must agree.
- [x] 3.6 Implement mixed manuscripts and the experimental journal with provenance, material grade, apparatus, ordered actions and controls. Test that a copied claim, an original trial and a repeated confirmation remain distinct, including when the player discovers the recipe before reading about it.

## 4. M3 · Complete the first research expedition

- [x] 4.1 Connect the tower stairs and road to the village built for M1. Add a glassmaker or equivalent custodian, one outlying collection site, trade or loan terms, and carrying limits. Walk out and back with an actual instrument. Verify its identity, condition and ownership at the bench.
- [x] 4.2 Place partial clues in a manuscript, a conversation and evidence visible on apparatus. Build the prerequisite check over knowledge, inventories, travel access and finite material quantities. Inject a clue hidden behind its own locked passage and a missing tool. Verify deterministic repair and a playable route from the starting inventory.
- [x] 4.3 Implement exposure, packing, scarce supplies and lasting expedition injuries. Exercise an early retreat with a surviving mage, an injured return that changes the next trial and a fatal journey that ends the campaign. Record trip time and actual resources spent.
- [x] 4.4 Connect a discovered heat procedure to an overnight hearth controller with a source, cutoff and manual override. Test a supplied night and one in which fuel or charge runs out. Compare room readings, supply use and the player's available work time the next morning.
- [ ] 4.5 Drive the full tower–village–tower journey using in-game actions on two contrasting seeds. Have a player unfamiliar with the solution explain a failed and a successful trial from the clues. Log any indispensable clue they could only have guessed and revise its placement.

## 5. M4 · Grow the other arts and household automation

- [x] 5.1 Add fictional herb species, seasonal growth, preservation and grade. Compare matched beds and storage conditions. Carry the measured grade into an alchemy or enchanting test.
- [x] 5.2 Implement rune inscription, exchangeable substrates, charging, triggers, wear and repair. Build a hand lever and runic drive for one set of bellows. Verify equal airflow at equal stroke rate and the expected loss of output if a linkage breaks.
- [x] 5.3 Add summoning with an address learned in the world, boundary, invitation, agreement, duration and upkeep. Test a compatible agreement, a changed rune and lapse of the pact. Verify that the being's actions obey the recorded terms.
- [x] 5.4 Add mechanical and enchanted devices for water, cooking and direct sustenance. Compare manual and automated delivery to the same quantity and body-state records. Empty a supply and verify the mage can resume manual work.
- [x] 5.5 Expose one new material, procedure and apparatus part as a documented example in editable folders. Install it in native and web packages, validate uniqueness and reproduce its result without changing C or WASM. Give every new asset an attribution entry.

## 6. M5 · Make distance, history and rivals matter

- [x] 6.1 Expand from the tutorial region to seeded settlements, routes, terrain, factions, kinship and dated events constrained by the vow. Test coherence, reference integrity and the same logical snapshot across native and WASM. Confirm an extra cosmetic draw cannot change a law or NPC.
- [x] 6.2 Assign rising baseline danger by travel distance from the starting tower. Use three independent signed influences for encounters, ecology, materials and anomalies. Compare two equally distant sites with different influences and a farther band with greater baseline danger.
- [x] 6.3 Add astronomy and field navigation using latitude, season, the day/night cycle and lunar phase. Test the equinox gnomon reference and use an observation to predict an actual journey or ritual window.
- [x] 6.4 Give AI mages their own research, travel, inventory, obligations and motives. Advance them from spent simulation time. Test a week of study against the same elapsed travel time, then pause and close the game. Verify neither real-world wait advances a rival.
- [x] 6.5 Make rival actions discoverable through purchases, testimony, correspondence or changed sites. Have a rival obtain a coveted manuscript, then follow its trail or an independent clue to the same unique procedure. Test the resulting cost and the persistent relationship.
- [x] 6.6 Run a fixed corpus on every `main` change and a proposed 1,000 seeds on a scheduled run with all four vows represented. Check unique law ownership, discipline limits, start resources, finite-supply reachability, return routes and history references. Keep minimal failing seeds and their action traces.

## 7. M6 · Realms and personal victory

- [x] 7.1 Build a complete human-world threshold and return path, then apply it to Heaven, Hell, Order, Chaos, Magic and Mundane. Each realm needs a learnable local rule, influence visible in the human world, a reason to visit and evidence or material the mage can bring home. Exercise safe passage and a failed crossing for each.
- [x] 7.2 Implement the rescue vow through the deepest circle of Hell and a return with the loved one. Test identity, passage, supply and recognition back in the generated home settlement.
- [x] 7.3 Implement dominion through allegiance and a sustained claim, investigation through an independent reproduction, and defence through maintaining wards during a breach. Finish each from a normal generated start with the prerequisites enforced.
- [x] 7.4 Exercise winning and continuing in the tower. Then exercise a death, restart the application and begin as another mage. Verify a fresh motive interaction, world identity, history, magical procedures and novice journal on the new run.

## 8. M7 · Qualify the full release

- [x] 8.1 Run the release candidate from freshly unpacked Windows, Linux and macOS distributions. Verify launch, audio, loose-file changes, save paths, an older save migration and failure recovery. Retain test and coverage reports alongside build identifiers.
- [ ] 8.2 Test the deployed artifact under the exact Pages subpath in desktop browsers, on physical touch devices and on a supported WebXR headset. Check title-to-play, mobile gestures for object handling, casting selectors, stereo views, seated reach, session exit and durable saves. Record device/browser versions and reproducible results.
- [ ] 8.3 Profile the populated tower and the densest outdoor site. Set reference devices at M1. Proposed frame budgets are 16.7 ms on desktop, 33.3 ms on mobile and the active headset's native refresh interval. Tune world buffer size, shadows, effects and asset streaming while retaining readable instruments and stable stereo.
- [ ] 8.4 Verify the CI deployment dependency graph by deliberately failing a unit threshold and a game-test fixture before release. A failed candidate must leave the previous Pages deployment live. Verify the passing release URL, top README link, notices and art attribution against the artifact actually served.

## Verification through every milestone

Run strict OpenSpec validation alongside the CTest and Lua unit suites. Calculate executable-line coverage for game-owned C and Lua **independently from unit runs**. Exclude tests, generated glue and third-party sources from those denominators, and report the pinned engine's own gates separately. Game tests then exercise normal controls, including mistaken actions. Their hits do not inflate unit-test coverage.

Use the engine spatial doctor with `--headless --doctor --fuzz-seeds` for geometry and camera checks. Use a Zauberer headless run with `tests/playtest.lua`, a fixed seed and a frame limit for player journeys. Test quantised simulation outcomes and instrument tolerances across architectures. Keep render captures, browser-console output and real-device observations as separate evidence. The trace from any failed case should identify its engine revision, game revision, campaign seed, vow and input sequence.

Inspect performance, content production time and playtest results at M3, when the complete research loop exists. Those measurements give the first defensible basis for scheduling the wider campaign.

## Implementation evidence

A fresh recursive clone of the first playable build passed the Windows, Linux, macOS and web jobs. The independent loose-file qualification changed a measured cast from 1,000 J to 2,600 J, replaced the tower atlas and replaced the recorded wind output with the native executable and WebAssembly checksums intact. Deliberately uncovered code drove C coverage to 81.99% and Lua to 88.66%, and both unit gates rejected it. [First cross-platform workflow](https://github.com/stbange/zauberer/actions/runs/46089372473)

The headset fixture drives two real WebGL eye images from the C renderer. It exercises standing and seated reference spaces, a DOM overlay and the in-world reading surface, controller selection, head movement, session exit and retries after a denied request or adapter failure. Physical headset and touch-device sign-off remains open.

The second cross-platform run passed the native distribution and WebGL, touch and simulated WebXR jobs. The GitHub Pages configuration step returned HTTP 403 when the workflow requested enablement. [Workflow and deployment log](https://github.com/stbange/zauberer/actions/runs/46090802807)

Four generated campaigns now reach distinct witnessed endings by walking, using the worktable, preparing a satchel and crossing the appropriate frontiers. Each continues in the original tower. The art fixtures exercise 1,920 seeded frontier and realm paths. Native OpenGL captures show all six destinations. [Rendered realm views](../../../docs/realms.jpg)

Native Linux and the Emscripten release produced identical quantized world and outcome records for both expeditions, all four vows and the saved worktable. Mouse, touch, keyboard and simulated immersive pointer play independently assembled the four selections from the two in-world sources, delivering a measured 1.0 °C rise in 250 g of water. Sleeping through an unheated morning killed the mage. Reopening the application preserved the terminal record. Accepting the very same vow under the same launch seed produced a new world. That sequence also passed a real browser close and fresh-tab resume.

The cross-platform comparison passed on Windows, macOS, Linux and WebAssembly. All seven campaign records agreed. [Cross-platform campaign run](https://github.com/stbange/zauberer/actions/runs/46093186736)

The slate now checks measured edge lengths and winding, each directed glyph, every chalk connection and the procedure’s compass rule. Two normal-control expeditions read the register, measured and set the pins, encountered a broken circuit and repaired it before conducting the long ritual. Bench, winter-bank and frontier fixtures measure reach against the attuned tower hearth.

The water-based still now relates atmospheric pressure to boiling point, accounts for fuel energy and latent heat, and limits recovery by the measured capacity of its ice jacket. A restarted second pass and an uninterrupted one had identical energy, yield and waste. Two player journeys ran matched trials with common material and with the addition order reversed. The journal retained their castings, material sources, yields and instrument readings alongside frozen quotations from the register.

The archive qualification generated all four vows on 1,000 seeds. It found and repaired 1,364 inaccessible candidate layouts among the 4,000 campaigns. Two normal expeditions encountered a rival’s prior claim. One found the original receiver and slate marks on the bridge, and one paid a clerk with binder. Paying left that mage a measure short for a later trial and required a second gathering excursion. Linux CI checks 96 seeds on every main change, and the scheduled workflow checks 1,000.

The rescue expedition now walks three distinct lower courts and a return stair on each floor. A wrong matrix leaves a broken impression at the flooded desk. A wrong name leaves the rescue open. Both the native game and shipped WebAssembly stopped in the House of Names, restarted in a second process with the correct companion, climbed out and reached the original tower. All seven logical records agreed. The geometry tests measured walkable return paths through all four depths on 160 seeds. [The three lower courts in native OpenGL](../../../docs/lower-circles.jpg)

The release archive fixture carries the original expedition’s two Z1 saves. Its newest slot has a rescue vow, a borrowed condenser, an anchor and three journal entries. The unpacked application upgrades revision 39 to revision 40, then recovers that same mage when the new slot is cut short. A temporary edit changes the inscription on the keepsake case, and replacing a loose recording puts the mixed wind at 997 Hz. [Original input saves](../../../tests/fixtures/winter-v1) · [Windows, Linux and macOS archive qualification](https://github.com/stbange/zauberer/actions/runs/46104084713)

The frame benchmark walks to ten camera sites. The winter bank produced 59 draw batches and 99 visible objects. A loose forward shader reduced the tower's median software OpenGL frame from 49.4 to 43.7 ms at 960 × 600. Correcting the browser's world raster reduced the median desktop tower interval from 400.0 to 150.1 ms on SwiftShader. Physical device qualification remains open. [Measurements and reproducible commands](../../../docs/frame-measurements.md)

The worktable input trial operates the graduated glass using recorded physical target IDs and millilitres. Headless C and WebAssembly, a real SDL window driven by keyboard events, and a portrait browser driven by taps produced the same seven entries. The pan read 72 g empty, 172 g filled and 72 g after transferring 100 g of water to the working still.

A folded workshop leaf led to an inscribed sidereal drive in one world and a word-and-focus enchantment in another. In a half-hour trial the unattended stars drifted by 2.146° and 3.037°. Hand corrections held both stars within 0.050°. The drives held both within 0.012° across a process restart, using 91 J each through the final observation. The optical field moved the Pilgrim’s Nail by 56 pixels and went dark when the actual shutter closed. Touch and immersed controller trials missed the wire deliberately and corrected it. [The star in the sight](../../../docs/sidereal-sight.jpg)

The winter commission tests two continuations of the same mage. At the calorimeter, 100 g of water rose from 4.000 to 6.392 °C and 250 g rose to 4.957 °C. Each run delivered 1,000 J. The early claimant received the village’s binder. After nine hours of kiln duty, Hugo of the Tide Tables had filed first using two supplies and received the same prize. A later filing still recorded the player’s work. The native and WebAssembly journals agree. [The sealed register](../../../docs/winter-commission.jpg)

The kitchen trial divides one prepared breakfast between two continuations of the same mage. A hand lever or a contact seal serves the same 200 g of water and 120 g of cooked porridge. After equal elapsed time, the body readings agree to one part per million, with 240 J and two plate strokes spent on the enchanted path. The fixture restarts during a thirty-second stroke, empties both vessels and drinks from the pantry by hand. A third continuation obtains a cooked serving from the keeper under a kitchen agreement.

The lamplighter pack supplies a loose mineral, a brass apparatus with a hinged shutter, two manuscripts and two distinct illumination procedures. Its light meter read 14.32 lx at one metre and 3.58 lx at two metres for the original 180 lm flash. Editing one Lua value produced 24.83 lx and 6.21 lx in a fresh campaign. Both the native and WebAssembly hosts kept the original campaign’s law after removing and reinstalling the pack, with identical executable hashes before and after. The registry rejects cross-pack collisions even when the declarations use different units, art names and energy costs. [Editable example](../../../game/packs/lamplighter/README.md)

A seed-42 mage who brought five 600 g billets across the bridge, closed the shutters and wound the proved hearth tracing kept the tower above 8 °C for all 924 minutes between sunset and sunrise. The anchor delivered 9,084 kJ. The room reached 12.2 °C by dawn and the mage took a new armillary reading. The same saved mage under manual control exhausted the active heat supply and died of exposure after 706 minutes. Both trials record the room extrema, dusk supplies, night’s expenditure and available research time.

A mage who lifted a hot iron handle still had 40 hours of recovery ahead after eight hours of sleep and a process restart. Three pours of 200 g retained 180 g barehanded, 190 g with clean linen support and all 200 g in the mechanical vise. The other water went into the catch tray. Matched distillations with the same fine lots and a strained wrist measured a smaller final yield without the vise. The living, torn, stale and terminal checkpoint cases run in the unit suite, and permadeath also runs across a real browser restart.

Three decisions at the same surveyed halfway cairn produced three different journeys. Turning back covered 3.2 km in 42 minutes 10 seconds and preserved the mage's health. Continuing brought a strained wrist home over 6.4 km in 133 minutes. The staff prediction of 12.1° compared with a 12.0° solar altitude on arrival. The injured mage lost 10 g from a 200 g pour and retained the full amount using the vise. Waiting until exposure reached 94% before turning back killed the mage 2,125 m along the return road. The application reopened on the terminal record. The notebook reports actual metres, time and food and water for completed and interrupted legs.

A mage took rooted silverfrond and two fronds from one winter-bank plant. After an overnight restart the sealed voucher retained 85% of its pigment and the open one retained 7%. Identical clay test plates began at 5.00 V. Five minutes later the protected film measured 4.587 V and the open sample 3.282 V. In the actual tower beds the unshaded and shaded divisions accumulated 32.2 and 9.6 effective degree-hours. An hour of frost lowered the harvested grade to common. Its film held 4.389 V against 2.676 V for bare clay. The journal records grade, origin, growing conditions and measured voltage.

The lunar sight uses the saved synodic phase, a 5.145° mean orbital inclination, a regressing node and a 0.52° apparent disc. The volvelle and sky share the computed bright-limb direction. The forecast brackets the geometric centre at the level horizon to one second. The clear-sky model applies a full-Moon zenith reference of 0.25 lx, a lunar phase function, airmass extinction and horizontal projection. Local terrain occultation, atmospheric refraction and transient cloud extinction are outside this mean-orbit calculation. [Lunar phase function](https://doi.org/10.1086/132921)

In the playable evening trial the mage read 175 cm beneath a one-metre staff. The arctangent gave 29.74° against a 29.27° model altitude. Two other campaigns at the same observing hour gave a faint crescent and a Moon below the horizon. The same village in a fourth campaign changed from 0.000 lx before moonrise to 0.036 lx after moonrise. All records arise from time spent at the village kiln and walking to the rule with ordinary controls. [Instrument and landscape](../../../docs/lunar-observations.jpg)
