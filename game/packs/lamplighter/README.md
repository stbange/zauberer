# The lamplighter

Read the lamplighter’s slip in the handwritten book or at the brass lamp on the worktable. Take a flake from the tray. The sight spell gives an immediate flash. The mounted reading lens uses the index ring, one flake, a minute of preparation and a supply of charge. A village guild register records the same two effects. Moonmica also occurs at the winter bank.

## Carry light on an expedition

Press the belt cell to the stand before picking up the lantern. Its brass dial reads joules and volts. A full 0.20 F cell at 60 V holds 360 J, enough for two flashes at 6 W for 30 seconds each. The mounted reading lens draws 3 W from the tower supply. Lifting a lit lens transfers up to 360 J from the stand to the belt cell for the journey. Its warm light then lasts up to two minutes on a full cell. Both the open mica and the light it casts travel with the mage.

Look down at the lantern, open the journal and choose **Lantern in hand**. The travel satchel also offers this page. On a headset, the lantern hangs from your tracked left grip. Raise it into view, squeeze the grip while walking to open the journal, and select the marks with the right trigger. With one right controller, its grip opens the journal and the lantern hangs at your belt. The journal records where you stood, the distance to the mica, your sightline and the cell reading before and after each trial. Time pauses while choosing. Releasing the spell spends five seconds and one loose flake, including when the glass is covered or the cell is exhausted. The two photographs show the shutter closed and open at the same bend in the stair. [Lantern on the spiral stair](../../../docs/field-lantern.jpg)

## Edit the installed game

The values at the beginning of `rules.lua` set luminous flux, power drawn by the reading lens, the stock of flakes and the weight of the lantern. A new campaign fixes its exact effects when its mage accepts a vow. Existing campaigns keep the light and procedure originally generated for them.

For example, change `flash_lumens=180` to `flash_lumens=312`, restart and begin a fresh campaign. An uncovered lamp should give **24.83 lx at one metre** and **6.21 lx at two metres**. The meter models a small uniform point source with a receiver facing it, using illuminance in lux equal to luminous flux in lumens divided by (4πr²). The GPU draws the lamp, its shutter and the coloured light it casts on nearby objects.

The native distribution reads `packs/lamplighter/rules.lua` from `game/scripts/modules.list`. To turn the pack off, prefix that line with `#` and restart. You can move the pack folder out of the installation. Restore the folder and the manifest line to reactivate the saved lamp. Its stored contents and remaining working time are preserved while the pack is absent. The English entries in `game/locales/en-lamps.json` keep journal text available. On the web, package the changed loose files with `tools/package_web.py` or update the static `manifest.json` file list when adding or removing files. An edit to an already-listed Lua script takes effect on the next reload.

## Register another pack

Load a new module before `scripts/interface.lua`. Give `Packs.register` a unique lowercase identifier and a `design(world)` function returning an ordered list of laws. Each law has a unique `variant` within the pack. Use a separate seeded `World.stream` for its design. Runtime callbacks in this example install campaign state, advance paid time, handle named actions, attach menus and synchronize scene objects. The rules and geometry can be edited independently. The original pack demonstrates each callback.

| Quantity | Accepted fields | Smallest increment |
| --- | --- | --- |
| Reach | `reach_mm`, `reach_m` | 1 mm |
| Onset and duration | `onset_s`, `onset_min`, `duration_s`, `duration_min` | 1 ms |
| Delivered power | `watts`, `power_kw` | 1 mW |
| Luminous flux | `lumens`, `kilolumens` | 0.001 lm |
| Linear polarization axis | `axis_deg`, `rotation_mdeg` | 0.001° modulo 180° |
| Colour temperature | `colour_k`, `colour_mk` | 1 K |

The registry checks the physical result, target class, method of targeting, reach, onset and duration. For illumination it also checks luminous flux and colour temperature. Choosing another unit, art, ingredient or energy cost for an otherwise identical effect produces a collision. When two packs declare the same exact effect, installation reports the conflicting physical signature before applying their new laws.

A pack's optional `component(campaign, class)` hook can return a single known identifier or an ordered list of known identifiers. The casting menu combines these with the starter vocabulary, keeping the first occurrence of each identifier. Choices and saved spell sequences use stable identifiers. The glasswright shows how a pack can teach new words, gestures and focus patterns at different locations. [Glasswright pack](../glasswright/README.md)

The automated qualification plays the original campaign, removes the pack, saves the same mage, restores the pack, and starts a fresh campaign with the edited flux. It checks the executable or WASM checksum before and after. [Qualification fixture](../../../tests/test_content_pack.py)

The rules are MIT licensed. The original models and surface atlas are CC BY 4.0. [Art attribution](assets/CREDITS.md)
