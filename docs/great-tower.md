# The Great Tower campaign

Choose a keepsake and a price, then select **Accept and enter the great tower**. Your vow and seed determine the parish and roads, the people who bear witness, the dated events you can investigate and the procedures needed to achieve magical effects.

## Your first morning

1. Look toward the hearth and **Inspect** it. Add a billet before trying to light it. Any fire you tend before accepting the vow carries over.
2. Press **M** and open **Tower floor plan**. Choose **Kitchen and scullery** to make the journey downstairs. The floor plan charges in-world time based on distance and load. You can also walk to a stair threshold, inspect it, and use the flight and its landing. Press **Esc** to stop a floor-plan journey.
3. Start the kitchen fire, add water and oats to the pot, and let them cook. The cistern intake is 8 m below the kitchen header. The windlass still draws from the same water supply.
4. Visit the library and read the folio and the copper plate. Their clues apply to the setup in the casting gallery. Use the word, gesture, focus and offering options in the order you discover. The clock pauses while you choose them.
5. Go to the entrance and inspect the gate. You can follow the road yourself or commit to the measured journey to the parish. Borrow a condenser from the glassmaker and copy the tracing of an alchemical procedure and a ritual.
6. Return to the stillhouse with the condenser. Use the furnace to collect and redistil the fractions. Carry the resulting anchor to the great hall. Inspect the floor circle or its individual pins and test the orientation of the glyphs, the spacing and the chalk joins.

The lower goods cage can carry a covered breakfast from the kitchen to the transfer at +45 m. The upper cage takes it as far as the solar at +96 m. Inspect a winding drum to read the cage height, counterweight reserve and reason for a stop. The clockroom has a separate eyepiece shutter. Its armillary records the daytime sun, and the equatorial sight uses the star chart and the clock to align its two verniers.

The washroom measures the hot and cold feeds and shows the resulting temperature. Used water goes to the sump, which you can empty from the foundation outfall.

## Beyond the tower

Open **Surveyed roads** in the survey map to see your local destinations. The parish, market, capital and port are linked by generated roads. The same road lengths determine travel for you, grain wagons and court couriers. Town interiors can be entered from their landmarks. Walk across a boundary to continue onto generated terrain. Local time, season and elevation affect conditions away from the home basin. When the local origin changes, the survey and the journal retain the world coordinates of parcels and witnesses.

Inspect the foundations to find one trace of the upheaval. The market beam and the seal in Order give independent evidence. The chronicle records competing creation accounts, dated realm contacts, and present disputes over the rights that survived the upheaval. Ferries, roadside strips and upland farms support different household trades and grain balances. A clerk can carry your reading from the market or parish to the royal city. The court records its source and year on delivery. Keep watch at the quarry to see the rival arrive and bind a stone fox to carry a sample back.

The field arts ledger includes 312 workings for this campaign. Its permanent recipe slots preserve learned workings in older saves. The weather ledger shows the tower intake and parish gutter separately, along with any borrowed rain still due. [The changes to the catalogue](../openspec/changes/expand-tower-and-world/magic.md)

## Screens from the preview

These frames show campaigns played in the browser and native builds. The native frames use the engine's capture camera.

| | |
| --- | --- |
| [![The oath screen before world generation](screenshots/great-tower-vow.jpg)](screenshots/great-tower-vow.jpg)<br>The vow screen before world generation. | [![The green chalk circuit seen from above](screenshots/great-tower-ritual.jpg)](screenshots/great-tower-ritual.jpg)<br>The ritual hall after correcting the reversed glyph. |
| [![The still and condenser in the tower stillhouse](screenshots/great-tower-stillhouse.jpg)](screenshots/great-tower-stillhouse.jpg)<br>The stillhouse after borrowing and fitting the condenser. | [![Snow-covered roofs in the generated market town](screenshots/generated-market.jpg)](screenshots/generated-market.jpg)<br>The market town where the dated beam can be read. |
| [![A sparse parish centre generated for one campaign](screenshots/generated-parish-hamlets.jpg)](screenshots/generated-parish-hamlets.jpg)<br>A parish divided into hamlets. | [![Another parish with houses clustered near the crossing](screenshots/generated-parish-ferry.jpg)](screenshots/generated-parish-ferry.jpg)<br>A parish clustered around a crossing in a different campaign. |
| [![A star centred on the clockroom sight](screenshots/great-tower-clockroom.jpg)](screenshots/great-tower-clockroom.jpg)<br>The centred reference star in the equatorial sight after dusk. | [![A rival mage binding a stone fox at the snowy quarry](screenshots/quarry-fox.jpg)](screenshots/quarry-fox.jpg)<br>The copyist's working and the fox's sample at the quarry. |
| [![Snowy valley after sunrise from the highest bedroom](screenshots/great-tower-winter-view.jpg)](screenshots/great-tower-winter-view.jpg)<br>The winter valley from the highest bedroom after sunrise. | |

The Zauberer contributors license the screenshots under [CC BY 4.0](../LICENSE-ART.md).

## Verification

| Check | Local result |
| --- | --- |
| C host unit tests | Passed at 98.70% executable-line coverage |
| Lua campaign and pack units | Passed at 96.03% executable-line coverage. The expansion fixtures exercise 256 seed-and-vow combinations and all 312 field entries. |
| Native and packaged WASM journeys | Both hosts walked the tower, borrowed the condenser, cast a spell, completed ordered double distillation, corrected a reversed glyph, and travelled to the market. All four vows were fulfilled on each of two seeds. A breakfast tray resumed from a stoppage after reload, the star aligned in the clockroom, and the quarry witness recorded one carried sample. A fireball trial in the parish recorded the same impact after reload. The two hosts produced matching results. |
| Desktop, touch and virtual WebXR | Chromium walked the floor-plan route and reopened the saved hall on desktop and touch. The simulated headset opened the new campaign in stereo. [Software-renderer timings](frame-measurements.md#great-tower-preview) |
| Original campaign | First-release native and WASM checkpoints restored their campaign, learned law and measured charge. The legacy native journey suite also passed. |
| Permanent death | Native and WASM both reopened a dead Great Tower campaign on the ending screen. Swearing a new vow created another world and preserved the old death record. |
| Extended walk and recovery | Both hosts completed a 37-flight circuit through both stairs and all 19 levels. Both recovered the same stopped tray after a truncated checkpoint. A separate native expedition travelled more than 31 km by surveyed roads and reached a further generated district. |
| OpenSpec and catalogue | All four OpenSpec changes validated in strict mode. The legacy 300-entry reference matches its catalogue. |

This preview exposes the new campaign alongside the original. The full plan still includes richer room services, continuous visibility between floors, regional governance and history, and qualification on a physical phone and headset. [Milestone status and acceptance criteria](../openspec/changes/expand-tower-and-world/tasks.md)
