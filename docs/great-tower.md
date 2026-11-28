# The Great Tower campaign

Choose a keepsake and a price, then select **Accept and enter the great tower**. Your vow and seed determine the parish and roads, the people who bear witness, the dated events you can investigate and the procedures needed to achieve magical effects.

## Your first morning

1. Look toward the hearth and **Inspect** it. Add a billet before trying to light it. Any fire you tend before accepting the vow carries over.
2. Press **M** and open **Tower floor plan**. Choose **Kitchen and scullery** to make the journey downstairs. The floor plan charges in-world time based on distance and load. You can also walk to a stair threshold, inspect it, and use the flight and its landing. Press **Esc** to stop a floor-plan journey.
3. Start the kitchen fire, add water and oats to the pot, and let them cook. The cistern intake is 8 m below the kitchen header. The windlass still draws from the same water supply.
4. Visit the library and read the folio and the copper plate. Their clues apply to the setup in the casting gallery. Use the word, gesture, focus and offering options in the order you discover. The clock pauses while you choose them.
5. Go to the entrance and inspect the gate. You can follow the road yourself or commit to the measured journey to the parish. Borrow a condenser from the glassmaker and copy the tracing of an alchemical procedure and a ritual.
6. Return to the stillhouse with the condenser. Use the furnace to collect and redistil the fractions. Carry the resulting anchor to the great hall. Inspect the floor circle or its individual pins and test the orientation of the glyphs, the spacing and the chalk joins.

## Beyond the tower

Open **Surveyed roads** in the survey map to see your local destinations. The parish, market, capital and port have distinct routes and local records. Town interiors can be entered from their landmarks. Walk across a boundary to continue onto generated terrain. When the local origin changes, the survey and the journal retain the world coordinates of parcels and witnesses.

Inspect the foundations to find one trace of the upheaval. The market beam and the seal in Order give independent evidence. The chronicle records competing creation accounts, dated realm contacts, and present disputes over the rights that survived the upheaval. A rival leaves the copyhouse on the campaign clock. If you meet the rival on the quarry path, you can witness the stone fox and its cargo.

The field arts ledger includes 312 workings for this campaign. Its permanent recipe slots preserve learned workings in older saves. [The changes to the catalogue](../openspec/changes/expand-tower-and-world/magic.md)

## Screens from the preview

These frames show campaigns played in the browser and native builds. The native frames use the engine's capture camera.

| | |
| --- | --- |
| [![The oath screen before world generation](screenshots/great-tower-vow.jpg)](screenshots/great-tower-vow.jpg)<br>The vow screen before world generation. | [![The green chalk circuit seen from above](screenshots/great-tower-ritual.jpg)](screenshots/great-tower-ritual.jpg)<br>The ritual hall after correcting the reversed glyph. |
| [![The still and condenser in the tower stillhouse](screenshots/great-tower-stillhouse.jpg)](screenshots/great-tower-stillhouse.jpg)<br>The stillhouse after borrowing and fitting the condenser. | [![Snow-covered roofs in the generated market town](screenshots/generated-market.jpg)](screenshots/generated-market.jpg)<br>The market town where the dated beam can be read. |
| [![A sparse parish centre generated for one campaign](screenshots/generated-parish-hamlets.jpg)](screenshots/generated-parish-hamlets.jpg)<br>A parish divided into hamlets. | [![Another parish with houses clustered near the crossing](screenshots/generated-parish-ferry.jpg)](screenshots/generated-parish-ferry.jpg)<br>A parish clustered around a crossing in a different campaign. |

The Zauberer contributors license the screenshots under [CC BY 4.0](../LICENSE-ART.md).

## Verification

| Check | Local result |
| --- | --- |
| C host unit tests | Passed at 98.70% executable-line coverage |
| Lua campaign and pack units | Passed at 96.46% executable-line coverage. The expansion fixtures exercise 256 seed-and-vow combinations and all 312 field entries. |
| Native and packaged WASM journeys | Both hosts walked the tower, borrowed the condenser, cast a spell, completed ordered double distillation, corrected a reversed glyph, and travelled to the market. All four vows were fulfilled on each of two seeds, with matching adjudication and evidence records across the two hosts. |
| Desktop, touch and virtual WebXR | Chromium walked the floor-plan route and reopened the saved hall on desktop and touch. The simulated headset opened the new campaign in stereo. |
| Original campaign | First-release native and WASM checkpoints restored their campaign, learned law and measured charge. The legacy native journey suite also passed. |
| OpenSpec and catalogue | All four OpenSpec changes validated in strict mode. The legacy 300-entry reference matches its catalogue. |

This preview exposes the new campaign alongside the original. The full plan still includes richer room services, continuous visibility between floors, regional governance and history, and qualification on a physical phone and headset. [Milestone status and acceptance criteria](../openspec/changes/expand-tower-and-world/tasks.md)
