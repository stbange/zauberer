## ADDED Requirements

### Requirement: Fresh campaigns generate geography after the vow

A fresh mage SHALL receive a fresh campaign identity after the vow is accepted. World terrain, village plan, inhabitants, institutions, history, myths and magical procedures SHALL derive from the versioned campaign inputs. Resuming SHALL recover the same identity. The bedroom vignette SHALL be usable while the generation count for historical and geographic content remains zero.

#### Scenario: Start twice and resume once

- **WHEN** two fresh mages accept the same vow with different campaign seeds
- **THEN** the release seed corpus demonstrates different street plans, terrain, households, political histories, creation traditions and procedures, including observable differences in the village.
- **WHEN** the original campaign is resumed
- **THEN** the original world, witnessed history and discoveries remain in place.

#### Scenario: Accept the first vow option

- **WHEN** a fresh mage confirms the first option after choosing a vow and price
- **THEN** the Great Tower campaign begins at the same position and heading in the bedchamber. An explicit choice opens the first-release layout, and old campaigns resume in the layout recorded in their checkpoint.

### Requirement: Human terrain and settlement continue beyond the starting region

The human realm SHALL generate traversable terrain on demand without a gameplay map edge. Shared terrain, drainage, route, settlement and sky boundaries SHALL be deterministic across region order, eviction and native or web execution. Distant settlements SHALL use bounded working memory and persistent identities for discovered people, places and objects.

#### Scenario: Approach two districts in opposite orders

- **WHEN** two journeys at the same campaign time enter adjoining districts from opposite directions, including across negative coordinates and a floating-origin shift
- **THEN** the boundary river elevations and outlets, crossing roads, surface geometry and celestial readings agree. A deposited parcel and the identity of an inhabited building survive eviction and return.

#### Scenario: See the same parish at three distances

- **WHEN** the mage surveys the parish from the bedchamber, approaches across the valley and reaches the same village gate
- **THEN** its bearing, apparent scale, roofs, entry road and ground-level plots agree. Its initial straight-line and road distances both fall within 2.6–3.4 km, and the road is at least as long as the sight distance.
- **AND** travel time reflects the actual path, weight, conditions and the sheltered descent.

#### Scenario: Follow the winter road through physical doors

- **WHEN** a mage descends the Great Tower, opens the gate and walks to the parish hall
- **THEN** each stair landing, gate and hall doorway preserves the player's position and heading across the threshold. A closed or barred door blocks passage. Choosing a floor on the map gives directions and spends no campaign time.
- **AND** the mage can save in the parish hall, resume in place, and walk the same road back to the tower. A deliberate realm portal or teleportation working can relocate the mage.

#### Scenario: Unbar a stair from its landing

- **WHEN** the mage approaches a barred door from either side of a spiral stair
- **THEN** the bar and leaf move at that landing. The player can walk through when the leaf clears the opening. The other end of the same stair keeps its own door state, which wayfinding considers.

#### Scenario: Walk into an occupied ward house

- **WHEN** the mage approaches a ward house from its street, opens its door and walks to its counter
- **THEN** the visible sill, the collision opening, and the official's desk share the same layout. A checkpoint preserves the position, heading, door state and ward identity.
- **AND** the mage can reopen the checkpoint and step back into the street. Existing checkpoints in the former interior keep their relative location and facing within the corresponding building.

### Requirement: Travel connects distinct biomes, settlements and six realms

The geography SHALL support multiple climates, ecotones, settlement forms and visitable cities dependent on a viable hinterland or trade route. Distance from the starting tower SHALL raise baseline danger. Local institutions, ecology and each of the three independent realm axes SHALL modify local conditions.

#### Scenario: Follow a surveyed trail to a realm threshold

- **WHEN** the mage chooses a frontier or halfway survey as a destination, follows the actual trail and reaches the threshold
- **THEN** selecting directions leaves the mage in place. The same world coordinates apply on either side of the frontier boundary in the human landscape, and the halfway staff measures the local sky.
- **AND** the realm opens only after its required working. The magical crossing keeps a return address in human world coordinates and heading, including after a restart inside the realm.

#### Scenario: Descend to the last circle of Hell

- **WHEN** the mage enters Hell by its prepared gate and approaches a closed stair grate
- **THEN** an attuned lantern can unlock the grate by spending a measured charge once. The mage must walk down the visible stairs to reach the next circle.
- **AND** the same stairs can be climbed back, and restarting during either journey preserves the mage's tread and facing. The outer threshold remains a magical crossing.

#### Scenario: Follow the road between generated districts

- **WHEN** the mage selects a neighbouring district in the survey map and follows the road
- **THEN** the same road reaches the square and connects to roads beyond the region boundary. The path and remaining distance update as the mage walks, and selecting the destination spends no time.
- **AND** after restarting across the boundary, the mage resumes at the saved position and can continue to the district's public hall on foot.

#### Scenario: Survey and survive a seasonal flood

- **WHEN** precipitation, evaporation and snow storage change the runoff on a new world's survey date
- **THEN** each downstream basin counts the same water leaving its upstream neighbours. The riverbed stays fixed while the estimated wet width changes. Surveyed causeways remain passable.
- **AND** a rising bank can leave the mage in the water at the occupied position. The mage can restart there, swim onto dry ground and read the water balance in the survey map.

#### Scenario: A ford, a city and an endpoint

- **WHEN** the mage leaves the parish, travels through a different biome to a city and follows documented conditions to a realm threshold
- **THEN** local materials, work and hazards reflect that region. The city has an identifiable source of food, and the reached endpoint permits an encounter and a return with a durable record.
- **AND** the release corpus exercises all six endpoints, including an investigation using ordinary apparatus in Mundane.
