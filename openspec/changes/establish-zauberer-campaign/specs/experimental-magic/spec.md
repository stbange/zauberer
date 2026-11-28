# Experimental magic

## Purpose

Players learn magic by manipulating materials, testing hypotheses and repeating procedures that have observable physical and magical consequences.

## ADDED Requirements

### Requirement: One procedure per exact effect and campaign

An exact effect SHALL be identified by its physical or magical result and parameters, including target class, magnitude, reach, targeting condition, onset and duration. Each exact effect SHALL have exactly one canonical procedure per campaign, shared by all mages. Related effects with different parameters can belong to different arts. Ingredient names, costs and art labels SHALL NOT make identical outcomes distinct.

#### Scenario: Detecting a duplicate

- **WHEN** an alchemical and a runic candidate have the same complete heat-transfer parameters in one world
- **THEN** the generator resolves the collision before play and exactly one procedure produces that exact effect.

#### Scenario: Different reach and duration

- **WHEN** a mage learns a brief immediate heat spell for a target in sight and a prepared overnight warming ritual for a distant hearth
- **THEN** they have discovered two distinct effects in the same family. The spell cannot warm a hidden hearth. The supplied long ritual can.

#### Scenario: A new campaign

- **WHEN** contrasting reference seeds generate procedures for an effect whose parameters are compatible with more than one art
- **THEN** the reference pair assigns it to different compatible arts with different recipes, and each world contains exactly one valid procedure for that effect.

#### Scenario: An inconvenient discovery

- **WHEN** a player follows a physically valid unpublished procedure matching the world's conditions before finding its book
- **THEN** it works and can be recorded in the journal.

### Requirement: Hands-on alchemical equipment

Alchemy SHALL track the identity, quality, quantity and condition of materials in individual vessels. The player SHALL be able to connect equipment, add ingredients in order, heat, shake, split fractions, mix and distil again. Each operation SHALL act on the batch actually in the apparatus.

#### Scenario: Comparing two batches

- **WHEN** the player repeats a recorded route with poorer material, or reverses two order-sensitive additions, while holding other settings fixed
- **THEN** a diagnostic observation changes and the measured yield or magical result reflects the affected condition.

#### Scenario: Identifying a cut before binding it

- **WHEN** a mage carries the glassmaker’s 740 g fork and tracer papers home, mounts its rail, marks a cold charge and isolates or mixes the two fractions
- **THEN** the glassmaker’s optical fork measures the actual tracer concentration in either receiver against its water blank. Doubling the optical path squares the transmitted fraction. Each exposure consumes charge and committed time. The notebook retains the receiver, path and observation after a restart.
- **AND** the glassmaker’s card identifies the campaign’s binding cut by a reference reading. Tracer lost with vapour or a discarded aliquot and tracer fixed with binder are accounted for separately from liquid retained in the still. When the mage drains the receiver completely between cuts, its next sample has the composition and binding behaviour of the new cut.

#### Scenario: Second distillation

- **WHEN** a player collects a fraction, mixes it with the specified reagent and runs it through the still again
- **THEN** the second receiver contains the result of that mixture, with measured quantities accounting for the residue, collected liquid and losses.

#### Scenario: Separate the parish inks

- **WHEN** the mage puts a donor spot 10 mm above the foot of a cellulose strip and lowers it into a measured bath
- **THEN** the charge comes from one finite donor thread. A submerged spot disperses both pigments into the bath. Above the surface, the front rises with the square root of accumulated wicking time at a rate affected by temperature, solvent and chamber cover. Committed time advances the separation while the menu and a closed game preserve the last reading.
- **WHEN** the mage blots short of the strip edge, reads both distances and cuts a band
- **THEN** the rule and notebook record the measured distances. The selected pigment transfers to the developer’s glass. Spent, discarded and retained colour account for the original donor mass. A recovered 100 mm loupe shows the scale at 2.5× angular magnification against a 250 mm reference distance.

#### Scenario: Read the second writing

- **WHEN** the measured donor lot and the copyist’s endorsement are used in the campaign’s appointed working
- **THEN** an alchemical wash uses the rinsed cut and its specified number of rocks, or a rune impression uses the comparison and its backing sign. The five-minute revelation draws 30 J. The physical lower text fades by the agreed time, and a transcription made in time survives the fading.

### Requirement: Spell composition from known choices

The casting UI SHALL offer every word, gesture and focus pattern the mage knows in its category. The player SHALL select these by mouse click, tap or keyboard navigation, interleaving ingredients in the learned order. Correct casting SHALL produce an immediate, short-lived effect on a target in sight. Casting SHALL require neither text entry, speech, drawing nor physical performance of the chosen gesture or focus pattern.

#### Scenario: All four elements

- **WHEN** the player selects the correct word, gesture and focus pattern but presents an ingredient at the wrong step
- **THEN** the cast misses the intended effect and yields a perceptible clue. Committing the correct order with a visible target applies the short effect immediately.

#### Scenario: A working requires the target in view

- **WHEN** a mage composes the same heat working while looking above the glass, with the pewter hood over the glass, and finally while looking at the uncovered glass
- **THEN** each release consumes one ingredient and five seconds. Only the third transfers the 1,000 J pulse into 250 g of water.
- **AND** the reading names the instrument and distinguishes a physical screen from a target outside the current field of view. Choosing components and turning to look leave the campaign clock paused.

#### Scenario: Headset and phone sightlines

- **WHEN** a mage turns or leans while the spell panel is open in immersive view
- **THEN** either tracked eye can see the target, the measured reach uses the tracked eye midpoint, and turning away changes the result before release.
- **AND** a swipe on the phone turns the view without operating the instrument. Its Interact button opens the worktable. A keyboard player can tilt the view vertically in fifteen-degree steps.

#### Scenario: An honest selection list

- **WHEN** a mage knows three gestures and opens the gesture selector for a spell that accepts one of them
- **THEN** all three are available, with no disclosure of the correct choice. Clicking, tapping and navigating with arrow keys and confirming produce the same selection.

#### Scenario: Measuring a five-second heat pulse

- **WHEN** a mage completes the sight working on a visible vessel
- **THEN** its five seconds deliver 200 J each. The journal keeps the starting mass, both temperatures, total input and ordered selections after a restart.
- **AND** if the mage dies two seconds after release, the vessel receives 400 J. The tile retains the unused reservation and the incomplete pulse earns no discovery or guild reading.

#### Scenario: Learn a local spell vocabulary

- **WHEN** the mage studies the tower glasswright’s leaf and practises with the village glassmaker
- **THEN** each source adds its own alternatives to the relevant selectors, charges time once and preserves its partial account of the order in the journal.
- **AND** a saved two-part working can be finished after restarting by mouse, keyboard, touch or an immersive controller, including when an installed pack adds several pages of words.

#### Scenario: Find an optical extinction

- **WHEN** the mage casts the campaign’s sight working on the open divided glass and turns the analyser through the extinction angle
- **THEN** the inset darkens against the clear reference according to Malus’s law, a rubbing preserves the correct device, and the two fields return to equal brightness after the working ends.
- **AND** fixing the cell with that parish’s rune or enchantment produces the opposite angular displacement for a longer interval after the binder sets.

#### Scenario: Carry a prepared lamp into the winter field

- **WHEN** the mage charges the lantern on its stand, takes it onto the stair and selects the learned sight working from the journal
- **THEN** the same words, gesture, focus and offering can light its exposed mica wherever the mage can see it. The spell debits the carried cell. The emitter and its light follow the mage into the stair and back outdoors.
- **AND** each release consumes five seconds and one flake. The shutter screens the target. An empty cell cannot draw power from the distant bench. The journal preserves the place, measured distance, sightline and energy before and after the release alongside the selected components. Saving and resuming preserves the cell, the remaining light and the recorded trial.
- **AND** a player on a headset without a DOM overlay can open the journal with the left grip and choose components with the right trigger. The lantern hangs from its handle under the tracked left controller. Moving the hand while keeping the head still changes both the sightline and the measured distance. With a single right controller, its grip opens the journal and the lantern can be sighted at the belt.

### Requirement: Spatial ritual circles and runes

Rituals SHALL evaluate glyph identity, position, facing, connectivity and the relative geometry defined in the procedure. Runes SHALL be usable both on a ritual surface and on a physical component.

#### Scenario: The compass mark

- **WHEN** an outward-facing glyph in an otherwise complete circle is reversed, then corrected
- **THEN** the relevant arc first fails to conduct and then conducts. Moving the whole layout together preserves a relative-only ritual. An explicitly north-bound ritual still requires its indicated bearing.

#### Scenario: Following the current to the first break

- **WHEN** the first outgoing strip is lifted and the second socket contains a wrong glyph
- **THEN** the first glyph takes an amber impression. Replacing the strip and trying again marks that strip as well. The second glyph stays white until the mage corrects it.
- **AND** the one-watt continuity check on a failed circuit uses 60 J in one minute. The journal records the glyphs and strips actually reached, the measured layout and the hearth distance. Editing the slate clears its surface impression and preserves the earlier journal entries.
- **AND** a correctly laid circle with insufficient source charge leaves the chalk and clock untouched. A funded vigil consumes one chalk, draws power for the hearth after preparation, and records a working circuit only if the mage survives to complete it.

### Requirement: Summoning, herbalism and enchantment

Each of these arts SHALL have performable operations, dependencies and observable outcomes. The condition of a harvested specimen, the compatibility of an enchanted substrate and the terms of a summoned being's agreement SHALL affect the result.

#### Scenario: Trace the origin of a failed enchantment

- **WHEN** the mage compares two identical supports fitted with fresh and spoiled fictional herb preparations
- **THEN** the recorded difference in condition explains the measured difference in charge retention for a procedure sensitive to freshness.

#### Scenario: A spirit's terms

- **WHEN** a complete summoning circle invites a spirit, and the player accepts its stated upkeep
- **THEN** the spirit performs the agreed action while the terms hold, and signals its departure when they lapse.

#### Scenario: A keeper’s safe conduct

- **WHEN** the mage copies the parish waybill and seats its three physical counters under the north stair window
- **THEN** the campaign’s compass setting and closing method determine the response. A summoning calls the named keeper for oats. A chalk ritual reveals the written terms for the same one-intervention effect in a different campaign. An employed keeper cannot answer a second summons, and the mage may decline terms before lodging charge.
- **WHEN** a sealed traveller takes a dangerous leg on the named road within the 6,000 m and three-hour limits
- **THEN** the guide or ritual light prevents one terrain strain, the journey consumes its usual provisions and elapsed time, and unused charge returns. Expiry, release, saving during the crossing and a second hazardous trip preserve the recorded use and energy balance.

### Requirement: Building magical and mechanical apparatus

The player SHALL assemble, inspect, operate and repair mundane and enchanted components through common physical connections. Inputs, outputs, capacity, upkeep and failure SHALL be observable for both.

#### Scenario: Different arts for the same instrument in different campaigns

- **WHEN** two campaigns assign the same calibrated six-hour sidereal drive to different arts
- **THEN** one accepts its seeded glyph and facing and the other accepts its seeded word and focus, while an incompatible plate consumes binder and leaves the spindle still. The effect identity includes rotational sense, period, delivered power, reach, onset and duration.

#### Scenario: Mechanism and enchantment in one machine

- **WHEN** the player fits a rune actuator to a bellows linkage and engages it
- **THEN** the bellows produce the same airflow as an equivalent hand stroke. Breaking the link interrupts the flow. Repair restores it.

#### Scenario: A sympathetic bell across the parish

- **WHEN** the mage varies the speaking length or tension of a borrowed monochord, plucks the wire and sounds it alongside its reference pipe
- **THEN** the simulated fundamental is proportional to the square root of tension divided by linear density and inversely proportional to twice the speaking length. The two sounds mix into audible beats with the frequency difference recorded in the notebook.
- **AND** striking a correctly tuned and marked bridge within range delivers one finite powered pulse to the distant bell and only an occupied copying house can send back an answer.
- **AND** restoring a checkpoint between delivery and the response preserves both counts, the reference frequency and the instrument’s physical location.
