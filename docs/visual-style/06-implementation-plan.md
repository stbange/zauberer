# Silverplate implementation

The OpenSpec task checklist tracks work and the [style guide](03-style-guide.md) governs appearance. The controlled reference set is the before/after evidence for art approval. Time estimates are engineering time and exclude asynchronous build queues and physical device availability.

```mermaid
flowchart LR
    C["P1 · Renderer"] --> S["P2–P6 · Playable slice"]
    S --> R["P7–P8 · Scene and gameplay checks"]
    R --> D["P9 · Package and release"]
```

| Task and estimate | Implementation, inputs and outputs | Gate, risk and reversible unit |
| --- | --- | --- |
| P1 · 1 h | Derive a game-local MIT post shader from the pinned engine. Apply the Silverplate value and chroma curve to the tone-mapped world. Keep engine files, boot and packaging intact. | Run `browser_frames.py` and native startup. Verify rasters and draw submissions in the four fixed shots. If the grade fails optical checks, retune it in the existing pass or revert the isolated shader. |
| P2 · 1 h | Edit the original scene art and air controls. Use the authored scenic valley floor and generated house positions. Add a loose CC BY 4.0 plume for small chimney wisps over packed snow and roofs. | Capture the matched window from the same pose. Compare haze, town and distance against the fixed simulation. Roll back the visual material and placement functions independently. |
| P3 · 1 h | Make distant slab and tree bases share a placement convention. Add seven CC BY 4.0 surface motifs for eight terrain families. Use the existing eight metre tiles and sprites. | Inspect the quarry, all terrain families and the camera on the road. Use the expansion and terrain tests through chunk and realm transitions. Roll back outer ground placement and fir anchoring together. |
| P4 · 1 h | Regenerate the 128 × 128 masonry texture with fixed seed and tweak workbench materials in the Great Tower. Keep the receiver mesh and existing labels. | Run `browser_gauge.py`, `reference_views.py` and the Great Tower tour. Revert the texture with the corresponding material values if inspection fails. |
| P5 · 2 h | Model the original stone fox in a single GLB and produce it from a documented checked-in source recipe. Bind the mesh in the wild, bound and summoned fox states. Preserve size, sample and timing. | Run the art unit and quarry journey. Use a fixed dock-side camera and an open field shot to verify value separation and binding. Revert the GLB and art call sites as one unit. |
| P6 · 1 h | Apply neutral UI colours to CSS, canvas and native. Retain fonts, existing UI shapes and positions. Use the existing focus, active and cursor information to mark control state. | Inspect native, desktop and touch vow and map, and WebXR folio. Run browser game and immersive UI journeys. Roll back palette per surface independently. |
| P7–P8 · 2–3 h | Capture actual terrain, realm, weather, instrument, fire, casting and ritual states. Inspect sight and content before publishing. Reuse unit and end-to-end suites. | Run image and simulated XR checks, both campaign expansion journeys and coverage. Close or record every coverage row in the [audit](07-verification.md). Revert only an offending presentation edit if it breaks normal play. |
| P9 · 1 h | Attribute the Silverplate art, record reproducible screenshots and measurements, then update the preview from the same packaged build. Submit the approved changes on `main` through existing platform CI and Pages. | Check both artifacts, OpenSpec strict validation and exact published revision. Keep release verification separate from physical-device trials in the current [protocol](../release-qualification.md). |

Each capture milestone checks image legibility together with play, frame cost and boot. Functional or mandatory-spec conflicts block a release claim. The public deployment can still be verified independently of pending physical tests.
