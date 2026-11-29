# Zauberer · Game and technical design

## Context

Zauberer starts with a question the player answers with their hands. On a winter morning, a mage wakes at the top of a stone tower. In the window recess lies a little case. Lift out a mitten and the mage remembers someone taken. Turn over a broken seal and the memory is of a city that cried for help. The player decides what the mage did then, what they owe now and what they are prepared to give up. They can reconsider before opening the shutters.

The room and these unnamed memories are authored. Accepting the resulting vow is the first call to campaign generation. Now the player can clear a patch of frost. The roofs, a frozen millstream and the distant road belong to places they can actually visit. One of the people down there knows something about their vow. For the next few minutes, the immediate problem is that their fingers are cold and the hearth is out.

The game repository began with its MIT license. The inspected upstream engine identifies itself as 0.2.0 and provides a C11 library, a data-driven runner, desktop OpenGL, WebGL2, Lua, a headless test runner and a browser shell with touch and stereo XR. Its own examples include an alchemy cart and a lighthouse. The game-specific procedures, campaign and quality gates described here are proposed work. [Engine revision inspected](https://github.com/stbange/engine/tree/9778deff69148bd411b95c536c92f76e056e194d)

## Goals and first playable scope

| Milestone the player experiences | What proves it works |
| --- | --- |
| **First playable · The Winter Morning** | Make a vow, see its village, light a fire, cook, drink, test one discoverable heat effect and resume the same morning after a save. The starter clue and materials are in reach. This is the first Pages release. |
| **First complete research loop · The Borrowed Still** | Spend an ordinary morning at the tower. Follow a lead into the village. Return with a missing instrument or clue, distinguish two experimental results, and use the discovery to keep the hearth warm through a night. |
| **Full campaign** | Discover techniques across all the arts, build a working laboratory, face rival projects, make journeys into the outer realms and resolve the vow that gave this world its history. |

The design target for the research loop is roughly two tower sessions for each excursion. It is a pacing target for playtests. The player chooses when to leave and how long to study.

## Decisions

### A personal reason for power

The opening interaction records a motive, a relationship or beneficiary, and a price the mage is willing to pay. Authored story fragments have roles such as witness, custodian and claimant. Generation casts these roles into a compatible family, settlement and faction history. A journal entry recalls the player's choice in ordinary language.

| Vow | Consequence generated in the world | Evidence of fulfilment |
| --- | --- | --- |
| Bring someone home | A named loved one disappeared on a particular winter road. A ferryman saw the crossing. Another mage needs the same passage. | Reach the deepest circle of Hell, identify the person and bring them home alive. |
| Rule the kingdom | A disputed succession gives the mage a plausible claim, an opponent and communities with leverage. | Secure allegiance and maintain rule through a challenge to it. Raw magical output alone cannot confer legitimacy. |
| Understand a phenomenon | Two schools disagree about an observed effect. Each protects a different piece of evidence. | Make a prediction, build a discriminating experiment, then let another scholar reproduce it. |
| Protect the kingdom | A breach once closed by someone close to the mage has opened near several settlements. | Find its causes and keep the wards working through a renewed incursion. |

AI mages have their own vows, skills, travel time, supplies and research projects. They compete for instruments, patrons and discoveries. An empty shelf, an entry in a loan ledger or an invitation from a rival makes that progress visible. They can trade, mislead, collaborate or finish a project first. A prior claim changes the player's route and its cost. Rivals advance only when the player spends game time, including during research, sleep and travel. Browsing the journal pauses the clock.

Fulfilling the vow gives the player an ending and the choice to return to the living mage's tower. Death ends the campaign. A new mage wakes in the opening vignette, establishes a motive, then generates a new world. Instruments, notes, injuries and relationships belong to the mage who acquired them. What the player brings to the next world is the ability to read a still, recognise a misleading observation and decide when to turn for home.

### The first working discovery

On one illustrative seed, the tower notebook contains a mundane sketch of a still and a margin note describing a thin blue ring on glass. The village glassmaker owns the missing second receiver. Their apprentice remembers that the ring formed only after the receiver was changed. Neither person has the whole procedure.

At the bench, the player weighs a fictional frost-salt, seats the receiver and adds the better of two specimens to a flask of meltwater. They warm it, collect an early fraction, exchange receivers, then shake the later fraction with a fictional ember seed. A second distillation leaves a blue ring. Collected too early, the same liquid clouds the glass. The still, balance, residue and journal allow the player to work out which step made the difference. Each vessel keeps real contents, so putting down the wrong receiver matters.

This seed's distillate transfers energy from a charged tile to a vessel touching it. Spending the last high-grade sample on the wrong fraction means another trip, a costly favour or a wait for the next harvest while rivals advance. If the player ignores a cracked receiver they can suffer a lasting injury. The notebook preserves what was observed even when the batch is lost.

Heat transfer is a family of effects. The following three illustrative records can coexist in **one** campaign, each with exactly one procedure. The numbers show how to distinguish the records and test them.

| Discovery | Parameters in this example | Procedure and evidence |
| --- | --- | --- |
| Alchemical warming | On contact with a vessel, deliver 1 kJ over one minute. | The blue-ring distillate on a charged tile. Touch and elapsed time are measurable at the bench. |
| Heat spell | On release, deliver 200 W to one vessel in sight within 6 m for 5 seconds. | Choose a known word, gesture and focus pattern, and present an ingredient in their discovered order. Block the sightline and it fails. |
| Hearth ritual | After twenty minutes of preparation, deliver 200 W to one attuned hearth up to 1 km away for six hours. | Orient a circle to the anchor and supply 4.32 MJ. Its long reach and duration are properties of this ritual. The hearth ledger can verify both. |

In another campaign, different materials and operations can produce an alchemical effect. A different discipline can own an exact effect where its capabilities permit. A long-range overnight effect is never assigned to immediate spellcasting. Later, a mage can fit a proven process to a controller. The controller operates its installed procedure and accounts for each activation. The payoff is waking to a warm room and finding its fuel ledger agrees with the night that passed.

### How a world acquires laws that players can discover

1. Give every exact effect a canonical, art-independent description. Include effect family, target class and area, magnitude and unit, maximum reach, targeting conditions, onset and duration. Normalise units and parameter precision before comparison. Cost, ingredient names and discipline are properties of the procedure. A changed cost cannot disguise a duplicate outcome.
2. After the vow, derive independent deterministic random streams for history, terrain, laws, clue placement and rivals from the campaign seed and generator version. For each exact effect choose **one** compatible discipline, then generate one recipe with material properties, tools, ordered operations and tolerances. Reject collisions and validate that a single canonical procedure satisfies each exact effect. Input tolerances, unit conversions and repeated written accounts all refer to that same procedure.
3. Enforce discipline limits before choosing recipes. Casting has immediate onset, short duration and a sight requirement. Long rituals can address distant targets and sustain an effect after extended preparation. Validate real equipment, finite supplies and observable clues. For each mandatory discovery make enough evidence available to distinguish the correct hypothesis. Redundant evidence teaches the same law. Replacement supplies have an economic or travel cost.
4. Place people, instruments, books and specimens according to trade, ecology and history. Run a solver from the tower inventory over travel gates, clues, quantities consumed, tool dependencies and return paths. Repair a bad placement deterministically. After bounded retries, place a known-solvable arrangement using this seed's laws.
5. Store the generated laws and the actual evidence placements in the save. Published instructions and experiments remain valid throughout that campaign. Across new campaigns, the player retains the skill of investigation while exact magical recipes can change.

```mermaid
flowchart LR
    V["Accepted vow and seed"] --> H["History, people and places"]
    V --> L["Magical laws"]
    H --> E["Place evidence and instruments"]
    L --> E
    E --> S["Check a route from the tower"]
    S -->|unreachable| E
    S -->|reachable| W["Reveal the village"]
```

### What each art feels like

| Art | What the player actually does | What they can learn from it |
| --- | --- | --- |
| Alchemy | Tare a balance, inspect grade, fit flask and condenser, pour, heat, exchange receivers, shake, mix and distil again. | Yield, temperature, colour, residue or an unexpected fraction identifies a variable to test. |
| Spellcasting | Open the casting UI. Choose words, gestures and mind patterns from all entries the mage knows in each category. Interleave selections with presenting ingredients, then release towards a visible target. Mouse click, tap and keyboard navigation perform the whole composition. | The mage enacts the chosen gesture and focus pattern. A word resonates, or a focus symbol fades when a constraint fails. All known choices remain available, including wrong ones. |
| Circles and runes | Mark a centre and axes, scribe or stamp glyphs, set facing and connect arcs. Some relations are geometric and others reference a compass bearing or a star. | A chalk break stops flow at that arc. A mirrored layout can reverse a directed relation while a complete rotation preserves a purely relative one. |
| Herbalism | Identify plants from observable traits, record site and season, grow comparison beds, harvest and preserve specimens. | A wintered sample and a fresh cutting may contain the same fictional substance in different quantities. |
| Enchanting | Select a substrate, lay a pattern, charge it, fit a trigger and measure leakage under load. | Capacity, duration and wear appear in a repeatable discharge trial. |
| Summoning | Establish an address, open and maintain a boundary, invite a particular kind of being and negotiate work, duration and upkeep. | The disposition and terms determine what the being will actually do. A witness or recovered name can matter as much as a flawless circle. |
| Artifacts and mechanics | Cut or fit supports, couple a drive to a load, connect conduits, install a rune, calibrate and repair. | A hand lever and a runic actuator can drive the same bellows. Both have measurable stroke, rate and an input cost. |

### Science belongs in the notebook

Track only quantities that change an observation or a decision. Simulate active stations at a fixed tick. Advance distant plants, rooms and rival projects in coarser intervals, splitting at state changes such as fuel exhaustion. Keep real material properties constant across magic seeds. Magical sources, sinks and transformations appear explicitly in the experiment record.

| Discipline | Playable application | Reference check |
| --- | --- | --- |
| Mathematics | Ratios on a balance, circle radii, angular bearings, tolerance and measurement uncertainty. | A rigid rotation preserves distances and relative angles. Reflection reverses handedness. |
| Physics | Hearth, drafts, pot and room exchange heat. Water flows between vessels under gravity. Fuel and airflow determine fire output and visible smoke. | With negligible losses, 41.8 kJ heats 0.25 kg of water from 20 °C to 60 °C. With the fire out, a warm room approaches outdoor temperature. |
| Chemistry | Solubility, concentration, phase changes and volatility determine what reaches the receiver. Fictional magical reagents have their own affinity data. | Account for starting mass in collected liquid, residue, spill and escaped vapour. A second pass starts with the first pass's actual output. |
| Biology | Seasons, light, soil moisture, frost, storage and growth stage affect the yield of a herb bed. | Matched beds with one changed condition produce a measurable difference under the configured plant model. |
| Medicine | Exposure, hydration, nourishment, fatigue and lasting injuries affect what the mage can sustain. A scald can impair a hand for days. Worsening exposure or injury can kill. | A saved wrist injury still limits carrying after sleep and reload. Warmth and water improve their respective needs on different timescales. Each preparation changes only the conditions its effect declares. |
| Astronomy | Latitude, season, solar direction and lunar phase determine shadows, observing windows and some ritual alignments. | At local solar noon on the equinox at 45° north, a vertical 1 m gnomon casts a shadow about 1 m long. A sighting time can be predicted before travel. |

The same book can contain a water table, a drawing of a pump, disputed testimony and a rune. Journal entries retain source, specimen, quantities, apparatus, ordered actions, readings and outcome. A copied claim, an observation and an independently repeated result carry distinct labels. The player can reproduce a procedure they learned by experiment before discovering its name.

Household magic follows the same accounting. A rune can open a fuel hopper, a still can supply water, and a later sustenance apparatus can provide measured nourishment and hydration directly while the mage studies. Maintenance or a depleted source brings those needs back into the day's work.

### The world beyond the shutters

Place the human world around the neutral point of three signed axes. Distance along a travel route from the starting tower sets a rising baseline for hazards and the cost of retreat. The three influences independently select phenomena. A remote mundane quarry can be dangerous through exposure and rockfall even where magic is weak. Two sites equally far from home can demand very different preparations.

All six endpoints are visitable realms whose influence reaches the human world. The proposed realm designs give each a field problem. Heaven preserves testimony and demands a binding promise. Hell retains the lost in successively deeper circles. Order has mechanisms that repeat at exact intervals. Chaos has landmarks whose configurations change by rules the player can infer. In Magic, effects persist in the landscape. In Mundane, mechanisms, astronomy and fieldcraft become essential as enchantments weaken. Near home, mixed influences appear as local exceptions worth investigating. A threshold needs an observable condition for entry and a return route that the prepared mage can survive.

An expedition begins with a question in the journal. The player chooses a destination and packs for the evidence they expect to find. A trip can turn on hospitality, barter, navigation or weather. A sprained wrist can force a choice between carrying an instrument home and keeping both hands free on an icy descent. Food and light spent on the outward trip are gone when the weather changes. Back in the tower, wet supplies, a loan obligation, an injury or a new specimen change the next experiment. Start with a village and one outlying site before filling a region with locations.

### Engine, data and saves

| Layer | Responsibility and boundary |
| --- | --- |
| `engine/` | Track upstream `main` as a pinned Git submodule. Use its C11 SDL3 platform, GL 3.3 Core / WebGL2 renderer, physics, audio, scene graph, voxels, VFS and XR submission. A game revision records its exact engine commit. |
| `src/` | Game-owned C11 host linked with `add_subdirectory(engine)` and `engine::core`. Own package discovery, input-to-action dispatch, fixed-step scheduling, save backing store and any measured native simulation kernels. Keep these small enough to exercise with CTest. |
| `game/` | Ship `game.json`, scenes, locales, scripts, art, sound and credits as ordinary files. Lua 5.1 owns the vow, science rules at the bench, arts, historical templates, rivals, dialogue, quests and journal. Keep laws and content keyed by stable IDs. |
| `web/` and packaging | One full-screen game. Fetch a manifest of individual files at project-relative URLs, load the engine's virtual filesystem and enter the same game. Native packages put `game/` and required runtime folders beside the executable and resolve them relative to it. |

The inspected runner starts an external `scripts/main.lua`. Its sandbox exposes a small set of globals and omits ordinary Lua `require`. At M0, prove a small ordered module manifest through the public VFS and `eng_runtime_exec_lua` before `eng_runtime_boot_game` invokes game initialisation. Use the same loading path in the native host, WASM host and automated game runner. The stock spatial doctor remains available for scene checks. Test a replacement module on disk and by HTTP with an identical executable checksum. [Public runtime API](https://github.com/stbange/engine/blob/9778deff69148bd411b95c536c92f76e056e194d/include/engine/eng_lua.h) · [Existing sandbox and boot path](https://github.com/stbange/engine/blob/9778deff69148bd411b95c536c92f76e056e194d/src/eng_lua.c)

Keep simulation values in SI units and give inventory, NPCs, sites, batches and knowledge claims stable identifiers. Serialize the generator and content versions, generated laws, vow, time, random-stream state, injuries, rival projects, active vessels, journal and changed world state. Alternate versioned checkpoints with generation numbers and integrity checks while a mage lives. A durable death record keyed to campaign identity overrides all older checkpoints. Serialize writers across tabs or processes and reject stale writes to a closed campaign. Record the death before offering a new mage. A new run receives a fresh campaign identity and seed after the new motive is confirmed.

Mount native saves in a per-user writable location. In the browser, mount IndexedDB at the actual writable save path and await population before boot and flush before signalling success. The stock shell mounts `/saves` while the game VFS writes under its writable game mount. Test both a mid-experiment reload and a reload after a lethal event. [Upstream shell](https://github.com/stbange/engine/blob/9778deff69148bd411b95c536c92f76e056e194d/web/shell_play.html) · [Save implementation](https://github.com/stbange/engine/blob/9778deff69148bd411b95c536c92f76e056e194d/src/eng_serde.c)

### Graphics, sound and controls

Model the room, hands and lab equipment as meshes with consistent metre scale. Use voxels for snowbanks, rock, terrain cuts and ruins. Small vegetation, distant activity, snowflakes and smoke can use sprites. Give hearth flames a seated fuel bed, rising embers and flickering light that follows actual combustion. Airflow carries smoke, wet glass catches the window light, water has a visible level, and distance fog leaves the village readable through the window. Use directional and local shadow casters where their occlusion can be seen. Fire should sound and look different as it dies.

Begin with a proposed 480×270 flat-screen world buffer, nearest-neighbour enlargement and a separate legible instrument and journal layer. In XR, retain native stereo projection, head tracking and sharp interaction targets. Apply the retro treatment chiefly to world materials and scene detail to preserve comfort. Measure desktop, mobile and headset frame time separately. Set device-specific budgets after profiling the room with fire, fog, liquid, smoke and a shadow caster active together.

| Platform | Handling a stoppered bottle |
| --- | --- |
| Desktop | Aim and pick up, drag to tilt, use the other hand or a key to remove the stopper, release to set it down. |
| Mobile web | Show controls automatically on touch devices. Walk and look with separate touch zones. In bench view, tap to hold, drag to tilt and use a reachable second action for the stopper. |
| WebXR | Use tracked controller pose or ray, grip to hold and rotate the wrist to pour. Offer seated reach, snap turning and continuous stick walking at a comfortable pace. Restore the current activity when the headset session ends. |

All controls produce the same operations, including quantity, tool, target and order. The casting selector shows the full known vocabulary in each category. Click or tap a choice, or navigate it with arrows and confirm with a key. In XR, point at the same choices and confirm. The game depicts what the mage does. No typing, voice, gesture tracing or focus-pattern dexterity is required to cast. Ritual placement and apparatus manipulation remain spatial activities.

## Risks and checks

| Risk | Early check and response |
| --- | --- |
| Procedural rules feel arbitrary or a vital clue is unreachable. | Blind-play contrasting seeds using only in-world evidence. Exercise a dependency solver with depleted stock and rival ownership. Repair failed placements and retain their seeds as regression cases. |
| Bench actions become an inventory menu or repetitive busywork. | Watch a new player explain a failed fraction from the actual apparatus. Keep the manual process available, then let a proven discovery save labour. |
| A powerful simulation looks convincing while giving the wrong answer. | Use conservation, controlled comparisons and reference observations before visual tuning. Preserve a headless trace for every failed reference case. |
| Coverage or engine examples give false confidence about the game. | Inventory first-party game files independently and collect C and Lua unit coverage separately. Exercise the real actions, saves, launch path and browser controls in additional suites. [Upstream coverage scope](https://github.com/stbange/engine/blob/9778deff69148bd411b95c536c92f76e056e194d/tests/check_coverage.py) |
| Low-resolution presentation makes runes hard to read or XR uncomfortable. | Test a mirrored glyph and a one-mark liquid reading on physical mobile and XR devices. Adjust overlays, contrast and sampling density independently of world texture size. |

## Release and migration

Keep source and deployment on `main`. The first playable deploy uploads a single-game static artifact through GitHub Actions to the project Pages URL. Retain build evidence and the last passing artifact. A broken build leaves the previous deployment in place. A defective release can be reverted with a new commit on `main` and its previously validated asset manifest. Upgrade saves on a copy, test an older fixture and preserve the original on failure. Each milestone below has its own exit test. [Implementation plan](tasks.md)

## Review decisions

The requested scope for this pass is a concept, OpenSpec proposal and detailed implementation plan committed to `main` for review. The campaign rules above incorporate the author's decisions on rivals, realms, effect uniqueness, selection-based casting, scarcity, lasting injury, death and personal victory. The keepsakes, first heat experiment, illustrative limits, tower-to-field pacing and proposed render resolution are design choices to test in the first playable builds.
