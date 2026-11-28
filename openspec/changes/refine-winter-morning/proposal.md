## Why

The first morning needs an obvious way to inspect the keepsake and use nearby objects. The bedchamber should show how light from the window, bench candle and working hearth changes where the mage can see.

## What Changes

- Keep the inspection action available while walking on desktop and touch. Reuse the game’s targeting and show a short instruction when there is no suitable target.
- Put the candle and hearth point lights at their visible sources. Cast local shadows from the principal bedchamber furniture and keep the exterior sun and moon shadows.

## Capabilities

### Modified Capabilities

- `tower-life` covers persistent inspection and localized bedchamber lighting.

## Impact

- The browser overlay and the shared inspection action.
- Loose game-owned lighting shaders and the bedchamber’s light placement. The pinned engine still handles the 3D scene and directional shadows.
