# Implementation plan

**Playable campaign preview.** The first option on the vow screen, **Accept and enter the great tower**, opens the new campaign. Both the tower walk and the library, stillhouse and great hall trial run through ordinary player controls and leave resumable campaigns. [Great Tower guide and local verification](../../../docs/great-tower.md)

| Milestone | Implemented in the preview | Remaining acceptance work |
| --- | --- | --- |
| M0 | Campaign version and stable law slots separate the new campaign from the original. A real older checkpoint was restored in native and WASM. | Complete the baseline fixture library and exercise all torn-write boundaries with expansion jobs. |
| M1 | The vow starts in the same bedchamber with the same pose. Both spiral lanes and the ritual gallery have walkable landings. Independent hinged stair doors and the great gate connect the floors and road. The floor plan gives directions. | Finish private room geometry, sound and lighting across thresholds, and uninterrupted journeys on physical touch and XR devices. |
| M2 | Independent hearths with working dampers and chimney outlets, 8 m well lift, kitchen tank, bath header, a bench-operated cooling branch to the stillhouse, roof rinse, shared outfall, ordered distillation, and full-scale chalk. | Extend the remaining workshop services and compare interrupted and continuous experiments at the remaining transfers. |
| M3 | Named workrooms, physical folio loans, daytime and sidereal instruments, and two braked goods cages. A parish cook uses the pantry and freight route. A millwright can be held by barred stairs and works from a reserved material and fitting. | Equip and dress the remaining side rooms, and extend scoped jobs to more staff, constructs and contracted keepers. |
| M4 | Seeded basin and parish roofs, eight biome families, balanced seasonal runoff and shared regional outlets, carved beds, surveyed roads through district squares, six walkable frontier trails, walkable halls and ward houses, and terrain and parcels that persist across changes of origin. | Move signed region keys to the C host, refine gradients and water surfaces at channels and crossings, and qualify streaming and longer journeys across more regions and on devices. |
| M5 | Household trades, named messengers and grain wagons on surveyed roads, paired grain accounts, a three-seat assize and dated royal, league and imperial succession rolls. Granary petitions, migration and witnessed injuries affect the local ledgers. | Grow wards from changing population and livelihoods. Extend justice, credit, government revenue and enforcement across more offices and districts. |
| M6 | Dated upheavals and six realm contacts, two creation traditions in their places of custody, and an independently dated split in a parish observance. Three dated episodes carry the upheaval forward into pasture rights, granary relief and the succession assize. | Extend the documentary chains and enrich independent investigations and consequences for each vow. |
| M7 | 312 field laws plus 17 originals, with stable legacy IDs. Includes witnessed rival workings, bounded ice, joint assent, a demon with custody of one stair key, and a measured millrace diversion. | Finish the remaining physical and social interactions in the revised catalogue. Qualify more public workings through normal controls. |
| M8 | Two native and WASM control journeys for each vow. An assize seal and stopped cooling-water parcel both survive a restart. A mid-cut save preserves heat, fuel, smoke and collected mass. | Test the remaining interruption and dependency-loss paths in the new campaign and measure save growth after extended travel. |
| M9 | External Lua and art, strict OpenSpec and separate C and Lua coverage gates. Actions builds and compares the new native and WASM journeys before Pages publication. | Capture the full visual tour and qualify new scenes on the reference phone and headset. |

## Next work · Continuous first-person traversal

Start with the bedchamber, the 104 m descent past the intervening floors, the entrance hall and great gate, and the seeded winter road to the parish. A door opens in place and the mage walks through it. The journey unfolds in real time, with the player free to stop, look around, or turn back anywhere. Real magical portals and explicit teleportation effects may relocate the mage.

- [x] Connect the Great Tower's stair thresholds, great gate and parish hall with continuous walking, and guide those walks from the floor plan and surveyed roads. Preserve position and heading when saving inside the parish hall. Exercise the round trip in native and packaged WebAssembly. [Round-trip game test](../../../tests/test_traversal.py)
- [x] Replace headset floor targeting with analogue walking. Keep short turning gestures, stop on stick release or while reading, and restore the same position after leaving the session. [Simulated headset test](../../../tests/browser_stride.py)
- [x] Preserve continuous altitude during personal flight and carpet travel, save in flight, and land where the mage steers or falls. Swim from the point of a water landing or wade ashore after the ford ice fails. [Field magic journey](../../../tests/test_field_magic.py)
- [x] Connect settlement halls and ward houses to their streets through operable doors. Preserve room and door state on reload, including the capital court, market guild and granary. [Expansion journeys](../../../tests/test_expansion.py)
- [x] Approach the receiver scale, proof gauge and clockroom eyepiece within reach. Ease the view from the player's position while preserving their footing and the paused clock. [Stillhouse game test](../../../tests/tower_experiment_journey.lua)
- [x] Animate each stair door at its own landing. Save its swing and bar state, allow operation from either side, and make the floor plan account for both ends of each lane. [Traversal tests](../../../tests/traversal_unit.lua)
- [x] Begin in the Great Tower bedchamber before generating the campaign. Keep the viewpoint, room and hearth state when the vow is accepted. [Round-trip game test](../../../tests/test_traversal.py)
- [x] Route the six frontier choices through the human landscape, with actual halfway survey stations. Keep a fixed return address for each magical crossing and move old frontier checkpoints to the surveyed trail. [Frontier journey](../../../tests/frontier_journey.lua)
- [x] Walk from the parish to all six frontier gates, record a survey, cross each prepared gate, restart and return to the parish on foot on both hosts. [Extended traversal tests](../../../tests/test_traversal.py)
- [x] Walk down and back up the physical stairs between the circles of Hell in the Great Tower campaign. Unlock grates with the lantern and keep the mage's tread and heading on reload. [Rescue journey](../../../tests/expansion_endings.lua)
- [x] Connect generated district squares to the surveyed road grid. Show the chosen route on the map, and travel between two districts across a region boundary with a saved restart. [District journey](../../../tests/district_journey.lua)
- [x] Walk an 11 km surveyed route through three regions and two signed seams. Resume in the middle district and enter the capital and market halls through their doors. [Extended district journey](../../../tests/district_journey.lua)
- [x] Enclose the infirmary, pact guest chamber and solar guest room with distinct radial walls and hinged doors. Preserve the walking passage around them and resume inside a closed infirmary after treatment. [Infirmary journey](../../../tests/tower_rooms_journey.lua)
- [x] Enclose and equip the herbarium drying room. Walk to the tray, move one specimen from its drawer and compare measured moisture after opening the vent and restarting. [Herbarium journey](../../../tests/drying_journey.lua)
- [x] Enclose the optical dark bay and oratory. Compare the proof fork under two door states and make a measured offering within reach of the altar. [Dark bay and oratory journey](../../../tests/optical_bay_journey.lua)
- [x] Give the bath, privy and embassy parlour their own radial walls and doors. Resume with both bath feeds still in the basin and walk through the independent privy door. [Interior journey](../../../tests/tower_rooms_journey.lua)

- [ ] Consolidate the remaining player pose records across rooms, stairs, and streamed terrain. Share doorway geometry between rendering, collision and the saved pose through the remaining room and legacy transitions. [Parish journey](../establish-zauberer-campaign/specs/world-discovery/spec.md#scenario-survey-the-parish-from-the-high-bedchamber-and-walk-there) · [WebXR movement](../establish-zauberer-campaign/specs/runtime-delivery/spec.md#scenario-walking-continuously-in-a-headset)
- [ ] Define the remaining private room doors and extend the shared door geometry and animation to those rooms.
- [ ] Replace the original layout's remaining ordinary parish, stair and lodge shortcuts with physical routes. Validate grades, crossings and street access across generated seeds. Verify that load, exposure, fatigue and rival activity follow walked time, and that reading and choices pause the clock.
- [ ] Qualify longer road journeys across multiple regions and settlement layouts, including relief and seasonal water crossings.
- [ ] Extend reachable close views to the remaining instruments and portable apparatus. Verify comfort during flight, falls and continuous stick movement on reference headsets.
- [ ] Exercise the remaining original-layout and in-progress shortcut conversions using their last recorded pose or corresponding physical checkpoint. Preserve the vow, discoveries, cargo and time already spent. Retire obsolete commands after covering their saved states.
- [ ] Complete the bedchamber–parish–home trip on the reference phone and headset. Compare position and heading after restarting, and check both stair lanes, barred doors, streaming and deliberate magical transfers on both devices.

## Boundaries and dependencies

| Layer | Proposed ownership |
| --- | --- |
| C11 host and pinned engine | SDL3 input, OpenGL/WebGL rendering and physical picking, portal visibility, streaming, chunk-coordinate math, collision, audio positioning, serialization I/O and platform budgets. Use a local floating origin for rendering. Keep scene coordinates stable at doorways and across stream boundaries. |
| External Lua generation and simulation | Tower floor and service definitions, recipes, seeded regional and historical rules, household needs, budgets, claims, religion, realm contracts, evidence placement, catch-up on committed time and vow resolution. Add focused modules around the existing World, Atlas, Parish, Stair, Campaign, Notebook and pack APIs. |
| Loose content | Versioned floor and settlement kits, instruments, sprites, voxel/material palettes, sound, glyphs, text templates and English locale keys. Packs declare capabilities, fields, appearance, dependencies and historical vocabularies. Original code uses MIT and original art/audio uses CC BY 4.0. |
| Campaign state | Manifest and generator version, initial seed and vow, stable IDs, clock, observations, current object custody, lasting edits, archives and pending actions. Frozen legacy definitions must remain loadable. |
| Verification | Use native CTest, Lua coverage, existing game journeys, browser automation, WebXR simulation and reference-device trials. First-party C and Lua each retain the independent 95% executable-line gate. |

M1–M3 form the tower track. M4 can start after M0 and supplies the geographical substrate for M5–M6. M7 needs physical rooms, social actors and evidence. M8 and M9 qualify the combined campaign. Each review build originates on `main`. Fresh mages are offered the Great Tower first, and both layouts can be exercised during qualification.

### Records to settle before content multiplies

| Record | Identity and minimum information |
| --- | --- |
| Campaign and law | Seed, vow and price, generator/content versions and independent stream namespaces. An immutable exact outcome signature and stable law slot own one generated procedure. |
| Place and space | Signed world-region and chunk coordinates, local position, region/settlement/building/floor/room IDs, entry portals, floor heights, occupiable volumes, source of geometry and saved differences. |
| Object and work | Unique object or lot ID, quantity and units, quality, owner, one current container or physical holder. Jobs reserve inputs and record paid time, custodian, destination, interruption and receipt. |
| Household and institution | Persistent members or cohort, livelihoods, residence, stocks, affiliations, rights, duties, costs and territory. Polities own claims by jurisdiction and period. Divine persons, cult institutions and realm denizens have distinct identities and relationships. |
| Event and evidence | Occurrence or interval in common time, local dating convention, causal parents, parties, effects, traces and distinct witness claims. Copies keep the reference to their source and their own copyist, biases and errors. |
| Geography and time | Boundary contracts for water, coast, roads and ownership, regional summaries, sky anchors, observation status, at-rest stocks and last accounted campaign time. |

## M0 · Capture the existing contract

After design review, capture a repeatable baseline for upgrades.

- [x] Archive the original winter campaign and a Great Tower dispatch in transit from published builds. Reopen the old dispatch in both hosts and verify it reaches the court once. [Winter campaign](../../../tests/fixtures/winter-v1/README.md) · [Great Tower dispatch](../../../tests/fixtures/tower-dispatch/README.md)
- [ ] Record fresh profiles for each vow, a first-release save, a learned original law, an active field servant, a partially drawn circle, a loan, a mid-stair hoist and a dead campaign. Retain the original generator/content identity and the current walk and frame measurements.
- [ ] Agree the room schedule and dimensions with a paper walk. Record the current bedroom, 8 m windlass, parish distance and 17 + 300 registry. Give each existing fixture a future physical destination.
- [ ] Define versioned size, time, energy, mass, altitude, bearing and effect signatures. Assign independent deterministic streams for relief, settlement, dynasty, belief, artefacts and recipes. Object placement or added translations must never consume a law's stream.
- [ ] Specify read and write rules for multi-record changes, atomic alternating checkpoints, browser persistence and deterministic recovery. Preserve legacy assets, evidence and learned recipes through the traversal migration.

**Exit test.** Restore the same old campaign in native and WASM. Compare its clock, vow, original law, loan holder, servant cargo, readable notes and death state. Reopen a torn checkpoint and recover the last committed action exactly once.

## M1 · Walk the entire round tower

Using the M0 measurements, build a player-scale greybox of all eighteen interior levels and the open crown.

- [ ] Define a polar floor layout with surveyed elevations, annular spaces, radial partitions, stairs, landings, hoist gates, doors and a column-free hall. Vary secondary partitions and doors by building history. Generate render geometry, collision, room IDs, interaction rays and map from the same dimensions.
- [ ] Make both stairs and the receiving bay physically traversable. Handle eye height, slopes, occupied thresholds, barred doors, deliberate falls, one-way drops and a recoverable interrupted stair journey.
- [ ] Feed the near tower and distant silhouette from the same section. Build recognizable landmarks, labelled thresholds and an accessible floor index. Keep the unopened bedroom independent of all campaign-specific data.
- [ ] Stream adjoining rooms through doors and the stairwell. Preserve firelight crossing an open door, cast shadows from nearby geometry, filter sound behind a closed door and maintain a usable scene during loading.

**Exit test.** Walk bed → kitchen → entrance → both basements → crown with keyboard/mouse, tap controls and simulated XR. Measure +104 m between bed floor and gate. Reach every interior doorway at player height. A continuous 2 m annulus remains walkable around a 20 m ritual with both exits open. Resume standing on the correct tread or landing.

## M2 · Live and experiment in the house

Use the M1 building for the first breakfast and a working journey through the library, stillhouse and great hall.

- [x] Retain the bath basin's heat and mass across a restart. Measure its temperature after five minutes with the door open, and verify the same drained mass through portrait touch. [Bath journey](../../../tests/tower_rooms_journey.lua)
- [ ] Carry the existing hearth, pot, water physics, injury and nutrition into named rooms. Connect the −3 m intake and +5 m kitchen header, bath mixing, heat loss, shutters, flues, distinct water stores and greywater. Give doors and containers saved state.
- [x] Keep the pre-vow morning interactive and transfer its committed local actions once at acceptance. Support tending the bedroom fire before or after the vow. Place a real route from a shelf, to the stillhouse, to a measurable working.
- [ ] Move the alchemy handling, vessel slots and instrument inspections into the stillhouse. Keep inventory identity while moving a batch, replacing a receiver, transferring heat and comparing the second run with a control.
- [ ] Translate the portable slate's circuit and existing circle geometry into measured, full-scale pins, radii, bearings and chalk paths. Let keyboard, touch and XR place, inspect, rotate and lift marks precisely. Charge material and time on committing each action.

**Exit test.** A fresh mage makes fire, cooks and drinks. A second journey reads two clues, borrows or obtains the condenser, executes both distillations, carries the result upstairs and diagnoses one reversed glyph. Repeat at a different seed with different ordered ingredients. Save mid-batch and mid-circle. Compare inventory, water mass, energy, timestamps and final result with an uninterrupted journey.

## M3 · Occupy the remaining floors

Extend the M2 work and transport rules to every room in the room book.

- [ ] Route the 17 original registered effects to their instruments. Complete the bath/infirmary, forge, metrology, summoning rooms, rune shop, spell gallery, stacks, archive, chapel, herbarium, observatory and domestic/private rooms with distinct storage and working clearances.
- [ ] Add physical book loans, shelf marks, herbs with documented origin, guest access, workshop repair and a household budget. Implement floor-specific light, heat, air, water, sound and handling at the fidelity needed for their instruments.
- [ ] Equip both goods cages, their +45 m transfer bench and their gates. Distinguish freight from passenger access. Give staff, keepers and machines cargo, route permissions, source and destination, maintenance or contractual terms, resumable jobs and refusal or fault states.
- [ ] Add wayfinding for known routes and apply load-dependent costs and encounters as the mage walks. Test section maps, seating, pointer reach and audible cues with the continuous movement controls.

**Exit test.** Deliver one covered breakfast to +96 m, close a service door during the second delivery, locate the stranded cargo, reopen the route and resume without duplication. Complete a daytime sighting and a night observation. Tour every named room and record its working object, characteristic sound or light and a journal result.

## M4 · Generate the basin and the land beyond it

Start from M0. Connect the generated home basin to the M1 window and gate, then make continuous outward travel possible.

- [x] Model daily precipitation, evaporation and snow storage within the regional water budget. Carve fixed beds and allow seasonal floods to immerse the mage at the occupied point, with a saved route back to a bank. [Flood and recovery journey](../../../tests/watershed_journey.lua)
- [ ] Prototype integer region keys in C and serialize the full signed coordinate words to Lua and WASM without passing large IDs through floating-point numbers. Start with 128 m terrain chunks, 4,096 m districts and 65,536 m planning regions. Benchmark and version changes to these sizes.
- [ ] Assign relief, drainage, coastlines and shared road exits at regional resolution. Use canonical edge owners and descending outlet ranks with terminal seas or lakes. Materialize local surfaces, climate, biomes and seasonal water from those contracts. Bound the amount of neighbour data needed for a single request.
- [ ] Derive latitude, local meridian and season continuously. Choose a home site with a snowy first morning, open view, 2.6–3.4 km sight and road readings, and reachable early supplies. Use a deterministic alternate site if the candidate fails. The ordinary parish walk and the silhouette use its actual footprint.
- [ ] Generate parish livelihood, households, plots, streets, rights, church or equivalent meeting place and necessary trade contacts. Connect the keys used by the existing glassmaker, copyist and rival stories to generated people. Build distant impostors from the same roofs seen close up.
- [ ] Add asynchronous on-demand chunk and city asset loading, eviction, floating-origin shifts and sparse player edits. Save a dropped parcel and harvested specimen under their world coordinates. Package only the local starting assets eagerly on web.

**Exit test.** At two fresh starts show visibly different parish plans, livelihoods and histories, walk to the roofs seen from the bed and check measured distance. Visit the same rivers, snow line and roads in reverse chunk order on native and WASM. Travel far enough to cross many regions and change origin repeatedly, including negative coordinates. Return to the same door and recover the parcel.

## M5 · Feed villages, cities and courts

On the M4 geography, build a reachable network of working settlements and governments that can raise and spend resources.

- [x] Generate a kingdom, coastal empire and market league with their own dated rolls and places of custody. Reveal an imperial seat from the paired compact, add it to the survey and record copies and any later succession assize in the journal. [Court and quay journey](../../../tests/polities_journey.lua)
- [x] Put dispatched wagons on surveyed roads and show the same shipment and credit at both offices. Exercise a restart while the wagon is on the road, arrival and settlement. [Grain wagon journey](../../../tests/grain_wagon_journey.lua)
- [x] Send a particular messenger along the surveyed road with a sealed reading and a named court recipient. Inspect the messenger after restarting and verify one signed delivery at the actual court. [Court messenger journey](../../../tests/courier_journey.lua)
- [ ] Build settlement growth from founding site, food or imports, transport and calendar. Materialize street blocks, buildings with inhabitable interiors, hinterland farms, warehouses, shrines, wards and local housing forms. Keep the seed-level location of each authoritatively referenced actor fixed.
- [ ] Implement stock flow, routes, delivery times and a few consequential obligations before expanding the civilization vocabulary. Model households, lords, towns, cults and merchants as holders of rights and duties. Generate a polity origin, succession rule, officeholders, tax base, claims, allies and dissent.
- [ ] Add kingdoms, tributaries, empires with provinces, and counterpart forms such as city leagues and pastoral confederacies. For distant districts use seasonal aggregates. Promote a named witness, office, debt or object into persistent individual state as soon as it participates in an event.
- [ ] Let rulers seek consent or credit, tenants petition or move, clerks preserve contrary evidence, and towns bargain. Local justice, news and rival movements use observed facts, paid travel and the common clock.

**Exit test.** Follow grain from a producing district to a city through a shortage. An unpaid shipment remains a debt on both books. During a succession dispute, two credible interests can produce different outcomes given different stocks, support and journeys. Reload while a courier is between jurisdictions and deliver the report exactly once.

## M6 · Generate deep history, religions and realm contact

Tie M4 geography and M5 institutions to a history the player can investigate across multiple regions.

- [x] Make both creation traditions discoverable at their desks, and investigate a split through the household book, provincial chapel charter and a human deposition in Order. Compare the sources in the tower archive. [Creation accounts journey](../../../tests/traditions_journey.lua)
- [x] Expose an older stone floor under a measurable deposit near the parish. Find the staff, set its zero, resume the measurement and compare it with a dated source at the archive. [Field evidence journey](../../../tests/research_fallback_journey.lua)
- [ ] Generate the shared event skeleton, then regional episodes with prerequisites and consequences. Include pre-literate traces, migrations, settlement/rebuilding, succession, at least one civilization-altering physical or magical event, and surviving, borrowed or lost techniques.
- [ ] Generate gods, cult descent, competing creation traditions, material practices, schisms, patronage and named realm contacts. Give all six realms distinct historical agency, a home-world trace, a visitable encounter and a means of return. Bind calendars and translations to source documents.
- [ ] Reserve cross-border historical anchors before detailing either side. Use stable event IDs, dated causality and footprint constraints. No claimant may inherit from an unborn ancestor, receive a messenger before dispatch or cite a document before its composition, unless a specifically registered observable law accounts for the anomaly.
- [ ] Place traces in strata, ruins, books, oral accounts, institutions and instruments. Generate an evidence graph for each vow with independent routes past any single fragile source. Support quoted claims, conflicting testimony, replicable observations and attribution in the journal.

**Exit test.** Independently date one upheaval from two regions and one realm. Name a surviving institution or practice it explains. Show two creation accounts with different reasons to exist. Walk a historical investigation from the tower to the evidence and back. Remove the first informant or let a rival obtain the manuscript. A costly, discoverable route still reaches the personal objective.

## M7 · Reconcile the catalogue with the world

With M2, M3, M5 and M6 in place, deliver the reviewed field ledger in a new campaign.

- [x] Bind the Bailiff of Borrowed Keys to a real stair latch and one physical key. Exercise the pact, occupied return, restart and receipt with ordinary controls. [Bailiff journey](../../../tests/bailiff_journey.lua)
- [x] Apply Mercy of the Millrace at the surveyed bank mark. Transfer a measured quantity from the holding box into the meadow and check the gauges and receipt across a restart. [Millrace journey](../../../tests/millrace_journey.lua)
- [x] Pair the Porter's Return Bell with one tray at the physical transfer bench. Preserve the binding on restart and record that tray's arrival at the solar shelf. [Freight journey](../../../tests/tower_freight_journey.lua)
- [x] Apply the [catalogue decisions](magic.md) at the campaign-version boundary. Preserve retired IDs and slots for legacy reads. Register 24 additions and the 15 revised entries, and exclude the 12 retirements from new draws and clues. [Registry and outcome tests](../../../tests/expansion_unit.lua)
- [ ] Bind target selection, light, cover, hearing, footprints, routes, named water stores and catchments to actual world objects. Retain the void, impact, expiry, source, recipient and custodian in the resulting record where applicable.
- [ ] Install each procedure through the generator's exact physical signature and its feasible arts. Validate clue and ingredient reachability. Give a portable, short, visible working and a long anchored operation different parameters. Generate descriptions from the registered outcome and localized words.
- [ ] Enable autonomous rival performances and scoped service jobs for spirits, demons and machines. Test personal flight, carpet freight, goodwill, blessings, harm, weather and historical evidence in ordinary public places.

**Exit test.** Resolve all 312 field and 17 original laws through the campaign API. Validate all 24 new entries by outcome-specific assertions, e.g. mill and meadow water balance, paired consent and receiver graduations. From normal controls observe a rival walking from town to animate a fox, cast in the parish, and return with one ledger entry linking the incident to its actual witness.

## M8 · Join the four campaigns and qualify durability

Exercise M1–M7 together through four personal endings that arise from the generated world.

- [x] Make the walkable Great Tower the first vow choice. Keep explicit first-release selection and test both starts through their normal controls. [Continuous journey](../../../tests/continuous_journey.lua)
- [ ] For each vow generate a particular person or institution, an earlier event, a current interested party, a material cost and a satisfactory ending. Respect permanent death, the accepted price and the option to stay in the tower after fulfilment.
- [x] Exercise 256 seed/vow cases and two control journeys per vow in both native and WASM. [Generator units](../../../tests/expansion_unit.lua) · [Expansion journeys](../../../tests/test_expansion.py)
- [x] Fulfil the research vow using independent quay and provincial records when the parish copyist is absent. Resume at the calorimeter with both dated sources. [Research recovery journey](../../../tests/research_fallback_journey.lua)
- [x] Compare saved checkpoint sizes at departure, a signed region seam and arrival after the 4.35 km district walk on both hosts. [District checkpoint sizes](../../../docs/great-tower.md#verification)
- [ ] Extend shuffled visit-order, conflicting archive and chunk seam coverage. Qualify loss of an informant for the other vows, failure of a lift, emergency retreat and extended post-victory play.
- [ ] Compare native and WASM generation digests for fixed inputs. Interrupt writes at each transaction boundary. Replay after interruption, long absence, weather debt, remote custody transfer and death. The latest completed action has one charge and one effect.
- [ ] Exercise the save/load and content-pack contracts with a real older distribution's profiles. Open an old campaign without rerolling geography, changing a recipe, reviving the mage or silently substituting a different effect. Starting a new mage selects the newly accepted version.

**Exit test.** Each vow succeeds from a fresh profile, one deliberate failure ends a campaign, the next mage receives a new world, and both victory and ordinary exploration survive a restart. Save and memory growth track recorded changes and bounded active working sets through a long expedition.

## M9 · Art, devices and publication

Qualify the combined M8 campaign and publish the documented release from `main`.

- [ ] Throughout M1–M8 build modular curved masonry and joinery, 3D instruments, voxel terrain/materials and distant sprites. For release reconcile apertures and sightlines with actual geometry. Match point lights, shadows, window daylight, flame, water, fog and smoke to their state. Keep original source assets editable beside the distribution.
- [ ] Profile the great hall, crowded market, winter panorama, book handling and region crossings. Use the project's desktop 60 Hz, phone 30 fps and headset 90 Hz references. Measure p95, streaming stalls, peak working memory and cold boot. Set memory and loading limits from the M0 reference hardware before broad content rollout. [Reference measurements](../../../docs/frame-measurements.md)
- [ ] Run separate ≥95% first-party C and Lua unit gates, pinned engine tests, automated native journeys and packaged browser journeys. Verify Windows, Linux, macOS, Web, portrait/landscape touch and WebXR controls. Record recoveries from lost graphics contexts and interrupted asset downloads. Confirm physical phone and headset results on named devices.
- [ ] Run the strict OpenSpec validator, provenance and catalogue drift checks, installable pack tests and the GitHub Actions publication gates. Capture real screenshots of the house, workrooms, parish variations, city, rival and historical evidence. Verify the served Pages distribution and the public README's first-line play link.

**Exit test.** The released artefact can open a fresh world and an old campaign. A player can walk the building, perform the three-art trial, reach a procedurally different city, investigate the upheaval and pursue any of the four vows. Publish pass/fail results with the release, including measured device performance.

## Playtest decisions at the end of each track

| Review | Evidence to bring | Adjustment if it fails |
| --- | --- | --- |
| Does a large tower earn the player's time? | A first-time player can find water, the library and the still by room cues, then explain a benefit of moving between them. Time a known return route with a load. | Move a landing or doorway, improve a sightline, change a delivery route or make one instrument portable. Preserve the building's measured shape. |
| Does this feel like another world? | Present two unlabelled playthroughs. Test whether players distinguish villages by plan, livelihoods, power and evidence as well as scenery. | Add a missing generative decision or consequence at its source before adding another place-name table. |
| Does the past change play? | Ask the player to point to two independent traces and name someone materially affected today. | Make the cause visible in land, property or ritual, and connect it to a person with an actionable claim. |
| Are the workings worth learning? | For each new working, obtain a correct trial, a control or failure, and a reason to use it after discovery. | Revise the effect, its evidence or its cost before it enters the new-campaign draw. |
