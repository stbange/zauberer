# A great tower in a world with a past

**Design proposal following the first playtest.** The four documents below describe a future campaign generation. The playable reference for this review is [Zauberer at 2a7020a](https://github.com/stbange/zauberer/tree/2a7020aa861309ab7832ff5fd12ecd26295228b6).

| Read | What it settles |
| --- | --- |
| [The round tower](design.md) | A dimensioned section, three floor plans, eighteen interior levels, the first morning, household labour, experiments and changes over a mage's lifetime. |
| [The human world and its six neighbours](world.md) | How a new landscape, parish, cities, civilizations, gods, competing creation accounts and a playable deep past arise after the vow. |
| [Review of the magical effects](magic.md) | A disposition for every existing registered working, the twelve proposed retirements, fifteen revisions and twenty-four additions. |
| [Implementation plan](tasks.md) | Dependencies, playable milestones, engineering boundaries, save compatibility and release evidence. All implementation tasks are open. |

## Why

The current chamber lets the player light a fire, handle apparatus and see a distant parish. An eight-metre cistern hoist, a sheltered stair, a generated historical deed and six reachable realms already give those activities consequences. Much of a mage's work still happens within reach of the bed. The human world generates a parish identity, distance, named connections and expedition sites from a relatively small vocabulary. The playtest asks for a building one could learn by living in it, and for lands whose geography, people and institutions have independent reasons to exist. [Current tower and stair](../../../game/scripts/stair.lua) · [Current world generation](../../../game/scripts/world.lua) · [Current atlas](../../../game/scripts/atlas.lua)

## What Changes

- Give the tower a continuous circular interior from its foundations to its open crown. Separate heat, water, heavy machinery, clean work, books and private life. Keep the bedroom floor 104 m above the entrance and let its window show the very settlement the mage can visit.
- Create the world's identity only after the player commits to a personal vow. Generate a playable winter basin and a shared deep history immediately. Extend terrain, settlements and historical detail on demand throughout an unbounded human realm.
- For the expansion, derive the window's sight distance and the road's walking distance separately from the same generated geography. Legacy campaigns retain their saved parish distance and existing journey.
- Give rulers revenues, creditors, rivals and limits. Give ordinary people households, skills, obligations and the power to refuse, petition, move or bargain. Give six otherworldly societies things they want from humans and histories of getting them.
- Put evidence in the player's hands. A charter, a spring in the wrong place, a scorch line and an instrument reading can tell different parts of the same story.
- Move magic into rooms, watersheds, workshops and public life. The proposed fresh-campaign catalogue contains 312 field workings and the 17 original registered effects. Preserve existing campaign laws and saves. [Current originals](../../../docs/magical-effects.md) · [Current field catalogue](../../../docs/expanded-magic.md)

## Capabilities

### New Capabilities

- `civilization-history` covers settlement and polity formation, ordinary people's agency, belief, historical causation and discoverable evidence. [Requirements](specs/civilization-history/spec.md)

### Modified Capabilities

- `tower-life` gains a connected inhabited building, distinct places of work and a physical household economy. [Requirements](specs/tower-life/spec.md)
- `world-discovery` gains unbounded geography, consistent distant and near views, and versioned exploration. [Requirements](specs/world-discovery/spec.md)
- `field-magic` gains the reviewed catalogue and effects that can operate across rooms, institutions and catchments. [Requirements](specs/field-magic/spec.md)

## Impact

The proposal uses the existing C11, SDL3 and OpenGL engine, external Lua packs, English localization files and native, web, touch and WebXR delivery. It extends the campaign's committed-action clock, seeded law identity, notebook, permanent death and four personal endings. The plan includes migration and regression journeys before any new generator becomes the default. [Existing campaign design](../establish-zauberer-campaign/design.md) · [Existing field magic](../expand-field-magic/design.md)
