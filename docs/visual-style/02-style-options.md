# Five visual directions for Zauberer

## The same four views

Each direction is judged on four moments from the existing game. **Window** is the snowy parish seen from the bedchamber at dawn, 104 m above the entrance and 2.6–3.4 km from the village. **Stillhouse** is the same round room at the working bench with its furnace, copper still, cold glass and graduated receivers. **Quarry** shows the named rival and the newly bound stone fox from normal first-person distance. **Vow** is the keepsake choice and acceptance panel in the fixed bedchamber before world generation. These are proposed treatments. Rendered captures of the current game are in the discovery report. [Baseline and shot list](01-discovery.md)

Two concept sheets compare the same subjects. These are generated art references for choosing a direction. The game already renders the four baseline scenes, which have their own captures and measurements. [Window and stillhouse concepts](concepts/window-and-stillhouse.png) · [Rival and vow concepts](concepts/quarry-and-vow.png)

Every option keeps first-person scale, credible material and light response, the low-resolution presentation, and the same reachable instruments, actor positions, effects, controls, saves and seeded world. Example swatches describe materials and interface roles under reference light. They can shift with weather and realm influence. A planned shot never changes the player camera or makes the target easier to reach.

| Direction | What the player notices first | Relative production cost | Feasibility for the current game |
| --- | --- | --- | --- |
| **1. Winter Naturalism** | Real distance, weather and the marks of ordinary work | Medium | Feasible with existing textured meshes, fog and local lights. Needs a representative material and lighting test. |
| **2. Painted Chronicle** | Handmade surfaces and the intimacy of reading a decorated folio | High | Feasible with painted atlases and flat, readable panels. Needs consistent art across the six realms. |
| **3. Mason’s Survey** | How the tower is built and how its instruments fit together | Medium | Feasible with modular mesh skins and the existing survey and instrument views. Needs a far-roof and stair test. |
| **4. Carved Workshop** | The weight and shape of tools, objects and people | High | Conditional on fitting stronger silhouettes to the current interaction volumes and draw budgets. |
| **5. Silverplate** | Depth and contrast in snow, smoke, glass and firelight | Medium | Conditional on keeping marks and states readable in both headset eyes and on small displays. |

**Recommendation · 1. Winter Naturalism.** It stays closest to the realistic retro look requested for Zauberer. It also suits a game where the player needs to infer distance, heat, water level and the condition of an instrument from what they see.

## 1. Winter Naturalism

Treat the tower as a working medieval household viewed through a coarse game raster. The mood is quiet and exposed outdoors, practical and close indoors. Construction, weathering and light explain the forms. Use physically proportioned buildings and people with readable silhouettes, and two scales of texture detail so grain remains quiet at a few metres. Show frost on protected surfaces, wear on hands and handles, and staining below joints. Representative roles are cloudy snow `#D4DADD`, distant air `#84959D`, slate `#475358`, worn oak `#6B5040`, copper oxide `#507267` and firelight `#DB8D4C`. Cool sky and warm flame remain separate sources. Directional and local shadows fall across real surfaces. The normal camera keeps its projection and movement. Any exposure correction follows measured reading conditions and stays stable during a turn.

- **Window.** The recess is close and dark. Roofs, river and successive ridges recede at their real scale through blue-grey air.
- **Stillhouse.** Condensation sits on the glass wall, soot gathers over the furnace, and a clear meniscus remains legible beside the enamel graduations. Believable liquid and particle motion follows the current batch.
- **Quarry.** Wet wool, leather and a pale apron identify the rival at a distance. The fox has fractured stone edges. Its deliberate first movement and a short binding trace signal the activation.
- **Vow.** A dark, quiet folio panel leaves the room visible. Use the existing readable sans serif for choices and the serif for the title. Keep keyboard focus and touch selection equally distinct.

Build the first slice with shared slate, timber, clay, cloth, iron and glass materials, better silhouette cues at workstations, and calibrated local lighting. Reuse the existing shadow, pocket and texture paths. The main costs are authoring coherent surfaces and shooting them at comparable times. The main risks are noisy stone, unreadable winter glazing and fog that hides route landmarks. Inspect each at the flat raster and in both headset eyes before expanding.

## 2. Painted Chronicle

Give the playable 3D world the deliberate marks of a painted chronicle. The mood is intimate and observant, with a little ceremonial richness reserved for vows, patrons and rites. Believable proportions and shade carry depth. Visible brush planes describe stone courses, folds and painted timber at the texture scale. Painted edges reinforce a readable silhouette at low resolution. Roles are vellum `#D7C7A3`, lampblack `#2B3030`, pine green `#405744`, lapis cloth `#365174`, madder `#874B46` and reserved leaf gold `#BA965A`. Baked paint marks carry surface detail and live light establishes actual illumination. Keep serif lettering for titles and citations, and use a plain legible face for actions and numbers. Printed ornament belongs to specific surfaces such as books and signs.

- **Window.** Large brushed snow planes and restrained ridgelines make distance read cleanly. The correct village footprint appears as small pigment-like blocks.
- **Stillhouse.** Wide paint strokes show the curve of the room and pump handles. Engraved numbers and the glass scale keep a quiet, clean background. A measured vapour plume remains a real 3D effect.
- **Quarry.** Work clothes read as broad fabric planes and a visible satchel. The fox has small broken rock marks and articulated movement. A brief dry-brush binding trace follows its actual ground contact.
- **Vow.** The keepsake becomes a small original marginal illustration. The selected response and price sit on a plain text field with a clear focus frame, shared by flat and immersive layouts.

Author reproducible atlas families by material and location, and reuse the same actual dome, room, camera and emitters. The lighter shader path is practical, while hand-painting and matching texture families across many locations is expensive. Brushwork near alchemy marks, busy parchment below text and realm painters drifting into incompatible proportions are the main risks. Use texture-distance and contrast inspections as early gates.

## 3. Mason’s Survey

Let good construction and visible measurement organize the world. The mood is steady, orderly and quietly ambitious. Seams, load-bearing piers, timber joins and metal graduations show how a place fits together. Massive room shapes and straight lines are legible while real curved masonry still surrounds the player. Keep tools visibly assembled from discrete pieces. Use limestone `#C5C0AF`, mortar `#77796E`, ink `#252D31`, patinated brass `#9D8654`, survey blue `#426574` and fired clay `#985E4D`. Even skylight finds corners, and point sources give real contact shadows. Surface edges and material changes guide the eye. The camera feels level and human-scaled, with familiar printed map bearings.

- **Window.** The jamb, sill, road bend and roof groups are crisp reference shapes. Layered fog keeps the roofs small and farther away than the ravine.
- **Stillhouse.** The furnace feed, pipe joints, drain and receivers form one visibly connected line. Material changes and engraved thresholds place the reading where the player measures it.
- **Quarry.** Silhouettes emphasize apron, satchel strap and work boots. The fox has separate, accurately aligned stone plates. Stepped joint motion and a localized pulse mark activation.
- **Vow.** Use one restrained column around the fixed keepsake view, strong dividers between the reason and price, and ordinary action labels. Carry alignment and spacing into the map and journals.

Refine shared modular kits, existing instrument meshes and the current survey presentation. Geometry work has a medium cost if repeatable trim and scale-mark assets hold across rooms. Additional seams can raise draw submissions and distant roof silhouettes can become too sharp. Place seam detail in shared textures where possible, sample close and far tower silhouettes, and check narrow passages with the same visual and physical door clearances.

## 4. Carved Workshop

Make the game feel built out of well-used, hand-shaped timber, cloth, stone and clay. The mood is heavy, tactile and inhabited. Wide polygon planes, deliberate bevels and uneven hand-worked facets give each object an identifiable mass while fixed dimensions keep tools credible. Shoulder shape and outer layers distinguish people. Sample roles are dark oak `#473527`, oiled wood `#926B42`, clay `#A05C45`, lichen `#657057`, charcoal iron `#3D4341` and whitish linen `#D2C1A2`. Broad local light picks up tool edges and timber joints. Coarse surfaces, chips and brush traces sit above the retro raster, with a stable first-person view and normal depth of field.

- **Window.** Thick hewn jambs give the close scale. Pine copses and roof clusters have strong shapes, with actual haze down to the village.
- **Stillhouse.** A strong wooden frame, hammered copper, cracked glaze and plain glass build a readable silhouette for each working part. Small smoke, condensation and material transfers give the scene motion.
- **Quarry.** A broad folded coat and a shovel-like satchel silhouette identify the rival. The fox snaps together in weighty stone segments with a brief settle at the end of its first step.
- **Vow.** A simple panel echoes the edge of the keepsake box. A clear relief highlight indicates the selected choice and a separate focus stroke follows the keyboard. Text sits over a quiet background.

Rework the priority prop and actor meshes as low-poly families, with surface details baked into textures to contain draw calls. Import with stable object IDs, origins, true functional dimensions and the same reaches. This needs the most original model work. The prototype must show that chunky handles and bevels match the places the player can reach and hold, and that the tower furniture leaves the current passages, stairs and XR landing clearance credible.

## 5. Silverplate

Compose the world in strong photographic values. Pale fog and snow, dark weathered materials, and small physically earned highlights make familiar places feel stark and spacious. Long atmospheric layers and the separation of adjacent surfaces carry the silhouette. Use silver snow `#D9DCDA`, fog `#AFB8BC`, blued steel `#5B6971`, ink `#252C31`, aged glass `#657C7C` and ember `#C7804F`. Preserve materially meaningful hues in mixtures, tracers and rituals. A restrained static grain belongs to the world view at its working raster. Keep the motion steady, readable and comfortable, and size highlights from actual light sources.

- **Window.** The sill sits against silver air. The river and sparse roofs remain discoverable through layered snow lines at the correct distance.
- **Stillhouse.** A narrow highlight follows the condenser rim and the water reads through the glass. Keep numerals distinct in the darker room and the chalk trace local to the affected part.
- **Quarry.** Silhouette and motion distinguish the rival from the fox. The bound seams catch a short localized warm tint. The step, glow and cargo remain independently readable.
- **Vow.** Quiet, mostly neutral text and a strong focus edge maintain contrast in front of glass or snow. Accessible status shapes and translated labels retain their meaning when chroma is low.

Prototype the tonal range with existing forward materials, light and fog, then evaluate whether a small shader curve is needed. Keep platform costs close to the reference render path. The risks are crushed detail, grain shimmer, tinted mixture ambiguity and different contrast in the two views of a headset. Its gate is a selection of real still, ritual, weather, night and stereo captures before applying the treatment broadly.

## Selection

Choose one of the five directions. The selected option becomes the visual contract for a representative slice first, with the four views above used for direct comparison. The eventual implementation plan and OpenSpec change will use that contract and the platform gates in the baseline report.
