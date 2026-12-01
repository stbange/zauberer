# Runtime and delivery

## Purpose

Players and modders can run the same campaign across supported platforms, manipulate the same objects and replace scripts and art without rebuilding native code.

## ADDED Requirements

### Requirement: Engine and editable distribution

Zauberer SHALL use the C11 SDL3 and OpenGL engine from `stbange/engine` under `engine/` at a reproducible revision of `main`. It SHALL ship Lua scripts, scenes, shaders, models, textures and sound in folders beside the native executable and as independently retrievable files on the web.

#### Scenario: Modifying a distributed game

- **WHEN** a modder changes a shipped Lua effect's duration and replaces a texture and sound, then starts a fresh campaign with those files on native or web
- **THEN** the changes are visible and audible while the native executable or WebAssembly module retains the same checksum.

#### Scenario: Open the tower before visiting a realm

- **WHEN** a browser opens a new mage’s tower
- **THEN** the opening can be played while the artwork listed for distant sites stays on the server.
- **AND** resuming inside a realm requests the shared and local models needed at the saved position.

#### Scenario: A model download is interrupted

- **WHEN** a committed expedition encounters an unavailable or unreadable model
- **THEN** the game preserves the location, journal, provisions and paid travel time while the player retries.
- **AND** retrying by touch or controller, or reloading the page on the journey, reaches the same destination with the same campaign outcome as an installation holding all assets locally.

### Requirement: First-person cross-platform controls and rendering

Windows, Linux and macOS SHALL run a native first-person 3D game. Emscripten web SHALL provide the same game with automatically enabled touch controls on mobile devices and optional stereoscopic WebXR on supported devices. All inputs SHALL operate the same workbench, casting and ritual actions.

#### Scenario: From door latch to glass receiver

- **WHEN** a desktop, touch or XR player moves to the workbench, picks up a receiver, pours, sets it down and selects a known gesture from the spell UI
- **THEN** the same target and ordered operations reach the simulation on each device. A touch player can complete the sequence by touch alone, and an XR player can point and confirm the gesture choice.

#### Scenario: Resume desktop browser mouse look

- **WHEN** a desktop browser player returns to walking with the mouse released
- **THEN** clicking the scene, using the Resume mouse look control or pressing L requests pointer lock without inspecting the aimed object or choosing an option.
- **AND** opening a reading panel releases the pointer. The player can still inspect deliberately with E or the Inspect control.

#### Scenario: Winter scene

- **WHEN** the player looks from a lit hearth through the frosted window
- **THEN** meshes, sprites and voxel scenery appear through the low-resolution presentation, with a moving flame light, occluding shadows, rising smoke, distant fog and visible liquid. The journal and instrument readings remain legible.

#### Scenario: Walking continuously in a headset

- **WHEN** a mage moves the locomotion stick in immersive play
- **THEN** the mage walks continuously with the same collision and doorway rules as flat play. Stick pressure controls walking speed. Both eyes preserve a continuous player pose, and the clock accounts for the actual distance, including changes of elevation.
- **AND** centering the stick, losing the tracked controller or opening a reading panel stops walking. A sideways flick on the turn stick changes the view angle in place. Leaving immersive mode preserves the committed position.

#### Scenario: Entering and leaving a headset session

- **WHEN** a supported headset enters immersive mode and later exits it mid-experiment
- **THEN** both eyes receive their correct viewpoint and controller poses can manipulate the bench. Returning to the flat screen preserves the current batch. A browser without immersive support can play in flat mode.

### Requirement: Durable and recoverable saves

A living save SHALL retain campaign identity, generated laws, injuries, rival state, knowledge, inventory, apparatus and unfinished operations. Restoring an earlier supported format SHALL preserve discoveries. Interrupted writes SHALL allow recovery of a living campaign. A recorded campaign death SHALL take precedence over every living checkpoint for that campaign.

#### Scenario: Interrupted collection

- **WHEN** the player saves mid-distillation and restarts a native process or reloads the browser
- **THEN** the same fraction is in the same vessel, with the same quantity and next pending operation. A failed write gives a visible error and allows recovery.

#### Scenario: Return through browser history

- **WHEN** the browser retains a tab in its navigation history and another tab resumes the campaign
- **THEN** the departing tab checkpoints and stops the simulation. Back navigation must acquire current ownership before the restored tab can accept input. After the active tab closes, reopening loads its latest committed observation.

#### Scenario: Close the tower while binding a journal

- **WHEN** a committed observation binds older notes into a separate file and the tab departs before IndexedDB finishes writing it
- **THEN** reopening restores the latest living checkpoint and the pages it names. A second departure without another campaign action still preserves that recovered revision. Pages already durable in IndexedDB can leave the emergency copy.

#### Scenario: Recover an evicted 3D context

- **WHEN** the browser loses its WebGL context at the bench or during a headset session
- **THEN** the game records a checkpoint, stops the simulation, ends active stereo rendering and displays the recovery control. When graphics return the flat game reopens with the saved apparatus. A supported headset can then start a fresh session.

#### Scenario: Open a high-density flat view

- **WHEN** a high-density phone viewport opens the game
- **THEN** the first WebGL drawing buffer already respects the flat-view raster budget. The scene and interface fill the screen when the opening controls appear.

#### Scenario: An optional polygon mode destabilizes the driver

- **WHEN** the browser supplies WebGL 2 and requesting its optional polygon mode would reset the graphics context
- **THEN** the tower renders with the core drawing modes on its first attempt and the player can interact with the opening scene.

#### Scenario: The first renderer is lost

- **WHEN** the browser initially supplies a zero-sized drawing buffer and restores it while the opening page is visible
- **THEN** SDL starts the tower on that restored surface in the same document. Shader compilation begins only after the opening surface can draw.
- **AND** if the surface stays unavailable or the context is lost during shader compilation, the game makes one automatic attempt to open a fresh renderer on the current checkpoint. A repeated loss presents a localized retry control. If WebGL 2 is unavailable, the opening screen explains what is required and permits another attempt.
- **AND** if the renderer is lost during play, the campaign checkpoints before a visible page attempts one fresh renderer. The mage can resume even when the driver never restores the old context. A repeated disruption before the mage acts or the renderer stays stable leaves a manual retry. A departing renderer releases its graphics context after the mage has checkpointed.

#### Scenario: Death takes precedence over a backup

- **WHEN** the current campaign has a recorded death and a previous living backup still exists, including in a second open browser tab
- **THEN** reload, crash recovery and stale saves cannot make the dead mage playable. Only a new campaign can start a new mage.

### Requirement: Test evidence for a release

Every playable release SHALL pass strict OpenSpec validation, unit tests measuring at least 95% executable-line coverage for each of Zauberer's first-party C and Lua groups, automated player-path tests and platform build checks. Untested executable files SHALL count towards the denominator.

#### Scenario: A weak Lua suite

- **WHEN** a candidate has 99% C unit coverage and 94.9% Lua unit coverage, or a required file is missing from the report
- **THEN** the quality gate rejects the candidate even when the headless game test succeeds.

#### Scenario: Unplayable content

- **WHEN** a candidate removes the only reachable starter resource or breaks a mobile workbench action
- **THEN** a seed or device game test fails with a reproducible case and the Pages deployment is blocked.

### Requirement: Publication and attribution

Source changes SHALL use the game's `main` branch. A passing web build SHALL deploy through GitHub Actions to the repository's GitHub Pages project URL, linked at the top of its README. Original code SHALL carry MIT licensing and original art and audio SHALL carry CC BY 4.0 attribution. Dependencies SHALL retain their notices.

#### Scenario: Visiting the release

- **WHEN** a player opens the README's first link after a successful deployment from `refs/heads/main`
- **THEN** the HTTPS project URL boots Zauberer, its assets resolve under the repository subpath, and the distributed credits identify creators, sources, licenses and modifications.
- **AND** release qualification compares the published WASM, scripts, realm meshes, audio and notices byte for byte with the artifact that passed the campaign tests. It checks the WASM media type and plays and resumes a campaign through that public address on desktop and touch.
