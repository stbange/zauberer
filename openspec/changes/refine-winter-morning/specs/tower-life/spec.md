## ADDED Requirements

### Requirement: The first-person web view has a visible inspection control

The web view SHALL present a clickable or tappable inspection control while the mage can walk. The same action and target rules SHALL apply to the button and keyboard shortcut.

#### Scenario: Find the keepsake in the first morning

- **WHEN** a player attempts to inspect while looking away from the keepsake and then turns toward it
- **THEN** the game gives a short direction while no target is available, and the visible inspection control opens the keepsake when it can be reached.

### Requirement: The bedchamber has localized point lighting and shadows

The bedchamber SHALL cast visible furniture shadows from the dawn light, candle and lit hearth. A cold hearth SHALL emit no flame light. The renderer SHALL keep the falloff near each local source and retain the exterior directional shadow pass.

#### Scenario: Light the hearth

- **WHEN** the mage lights the prepared hearth and looks around the room
- **THEN** nearby exposed stone and iron grow warmer and brighter. A surface behind opaque furniture receives less of that source’s light than an unobstructed surface.
