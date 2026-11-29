## ADDED Requirements

### Requirement: Silverplate world presentation

The game SHALL render the Silverplate value treatment in the existing post-processing path on native, WebGL and immersive surfaces. Its retro raster, timed lighting and distinct high-chroma cues SHALL remain usable. The grade SHALL add no fullscreen pass, time-varying grain or interface filter.

#### Scenario: Weathered materials in the winter opening

- **WHEN** the mage looks from the tower in the morning of a generated campaign
- **THEN** snow, ridges, river and village are rendered with separable values at their established apparent scale, with light and haze coherent with the scene.

#### Scenario: Main view and stereo view use the same tonal treatment

- **WHEN** the player enters or leaves the immersive view
- **THEN** the scene uses the same tonal treatment and retains world scale, stable per-eye lighting, aim and selection.

#### Scenario: An instrument remains legible during phone rotation

- **WHEN** the mage views a receiver scale and rotates a high-density phone to landscape and back
- **THEN** the world follows the viewport within the flat raster budget, and the same graduated scale and touch actions are available in both orientations.

### Requirement: Physical signs remain readable

The game SHALL keep visible, readable apparatus graduations, ritual marks, local shadows and transition cues in Silverplate. Grounded landmarks and character silhouettes SHALL retain their simulation positions and functional clearances.

#### Scenario: The stillhouse receives a batch

- **WHEN** the mage examines the receiver scale under its ordinary in-game light
- **THEN** the marks and the selected receiver remain legible in desktop and touch views and the journal still reports the same measurement.

#### Scenario: A rival binds the quarry fox

- **WHEN** the mage encounters the travelling copyist and the newly bound stone fox
- **THEN** the fox outline and sample are distinguishable against the local terrain and its connection, location and state reflect the actual campaign.

### Requirement: Interface retains clear actions on all supported inputs

Text, choices and directional markers SHALL use Silverplate roles with distinct non-colour shapes or boundaries for focus. The game SHALL preserve the current layout, accessible controls and translations.

#### Scenario: Choose the motive before entering the tower

- **WHEN** a player opens the keepsakes on desktop or touch and reaches the vow
- **THEN** the motive and price are legible and all choice and accept actions remain reachable.

### Requirement: Reproduce visual evidence and keep loose assets

The project SHALL record matched rendered evidence from representative scenes and retain the editable game art, code and shader files in supported packages.

#### Scenario: Verify the packaged presentation

- **WHEN** the same seed, time and viewpoints are loaded from a staged or published game
- **THEN** the project can compare its real world and interface frames, preserve its relative asset paths, and reproduce its original Silverplate assets from checked-in authoring source.
