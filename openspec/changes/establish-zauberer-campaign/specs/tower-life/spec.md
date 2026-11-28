# Tower life and natural processes

## Purpose

The tower is a home and a laboratory where ordinary work gives players repeatable ways to measure science and put discoveries to use.

## ADDED Requirements

### Requirement: A habitable winter tower

The tower SHALL start cold, with an unlit hearth, a bed, a cooking vessel, water or snow and accessible fuel. Heat, ventilation and fuel SHALL affect comfort. Players SHALL be able to cook, eat, drink and rest and observe the consequences over game time.

#### Scenario: The first breakfast

- **WHEN** the player tends the hearth, melts available snow or uses stored water, cooks breakfast, eats and drinks
- **THEN** the room warms over time, the pot contents change state, supplies fall by the amount used, and hunger and thirst respond independently.

#### Scenario: Leaving the hearth

- **WHEN** the fire exhausts its fuel with the room warmer than outdoors
- **THEN** the flame subsides, the room cools over time and the player can gather supplies and relight it.

#### Scenario: Thawing a handful of snow in the ritual warmth

- **WHEN** the last wood has burned away and the hearth working keeps the chamber above freezing
- **THEN** snow in the kitchen pot gains heat from the room. The mixture stays at 0 °C while liquid and ice coexist. Ice retreats from the surface as the shelf readings show more liquid.
- **AND** a 100 mL cup can take its portion from plain, cool liquid once enough has melted. An unsuccessful dip leaves the pot and clock untouched. A successful dip takes the liquid and its heat, leaves the ice and crock in place, and supplies the mage with a drink. The state of thaw survives a save and restart.

#### Scenario: Fetching water from the well house

- **WHEN** the mage walks down the tower stair and saves on a tread
- **THEN** the camera and any carried measuring glass follow the actual floor height. Reloading preserves the landing, heading and depth. The stair windows open onto the generated parish.
- **WHEN** the mage dips the one-litre bucket, rigs one or two supporting falls and hauls the line
- **THEN** the water leaves the same finite cistern that serves the workshop. Doubling the falls halves the pull and doubles the line needed for a given lift. Work includes the bucket tare, height and efficiency. Decanting at kitchen level transfers only what the tank can hold.

### Requirement: Ordinary science is repeatable

The game SHALL give ordinary materials, bodies, plants and celestial observations consistent behaviour across magic seeds. The player SHALL be able to measure quantities and compare them with a written prediction. Any magical energy or material contribution SHALL be explicitly accounted for.

#### Scenario: Calibrating a kettle

- **WHEN** an insulated reference vessel transfers 41.8 kJ into 0.25 kg of liquid water starting at 20 °C, with heat capacity 4.18 kJ/(kg·K) and negligible vessel heat capacity
- **THEN** its indicated temperature reaches 60 °C within 1 °C across the reference campaign seeds.

#### Scenario: Reading the garden

- **WHEN** two otherwise identical herb beds experience different light or frost exposure
- **THEN** growth or specimen quality follows the recorded growing conditions.

#### Scenario: Reading the sky

- **WHEN** a mage at 45 degrees north measures a vertical one-metre gnomon at local solar noon on the equinox under clear skies
- **THEN** its shadow measures approximately one metre.

#### Scenario: A tracked winter star

- **WHEN** a mage sets the equatorial hour circle and declination arc from the winter chart after civil twilight
- **THEN** a centred star yields a bearing, altitude and angular residual in the journal. A fixed spindle shows the star’s subsequent motion, a hand correction brings it back, and a powered spindle can follow it across a save and restart.
- **WHEN** the shutter closes
- **THEN** the image leaves the optical field and a new bearing cannot be recorded.

#### Scenario: Recovery after exposure

- **WHEN** a cold, dehydrated mage drinks and rests in a warm room
- **THEN** hydration and exposure recover on their respective timescales. A single meal affects the needs it supplies.

### Requirement: Scarcity, lasting injury and mortal consequences

Failed experiments and expeditions SHALL consume actual inventory and game time. A hazard of sufficient severity SHALL cause an injury that persists through sleep and saving, impairs relevant activities and can worsen. Lethal exposure or injury SHALL cause character death and end that campaign.

#### Scenario: The last high-grade specimen

- **WHEN** the player ruins the last high-grade specimen in a failed trial
- **THEN** it is gone from inventory and the vessel contains the failed batch. A replacement requires an available real source such as a trade, harvest or excursion.

#### Scenario: An injured mage comes home

- **WHEN** a mage returns with an injured wrist, sleeps and reloads a living save before it heals
- **THEN** the injury and carrying restriction persist. Recovery consumes in-world time and relevant care, and severe untreated deterioration can be fatal.

### Requirement: Earned household automation

Discovered magic SHALL eventually be able to take over heating, cooking, eating and drinking by supplying heat, nourishment or hydration to the same state as manual actions. Devices SHALL expose their supply, throughput and upkeep, and allow the player to resume manual work.

#### Scenario: A morning won back

- **WHEN** the player installs and provisions a tested hearth controller and sleeps through the night
- **THEN** the hearth responds to its setting, consumes the recorded fuel or magical charge and leaves measurable warmth in the morning. When its supply runs out, the hearth can still be tended by hand.

#### Scenario: Sustenance during research

- **WHEN** a proven device supplies food energy and water during a long study session
- **THEN** the mage's nourishment and hydration change by the amounts delivered and the device consumes the corresponding supply.
