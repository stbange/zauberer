# Release qualification

Use the commit and archives from one passing `main` workflow throughout each check. Record the commit, device model, OS and browser versions, display refresh rate and any changed rendering settings with the results. [Builds and evidence](https://github.com/stbange/zauberer/actions/workflows/game.yml?query=branch%3Amain)

## Observe a first research journey

Give the paragraph below to a player who has never read the recipe or seen an expedition. Let them use the controls, the instrument labels and anything they find in the game.

> Start a new mage and choose a reason to pursue power. Investigate the tower, find a piece of equipment you need in the village and bring it back. Try it at the worktable. Show one unsuccessful trial and a later result you trust. Describe what you observed and what you changed.

The two expedition fixtures use seeds `42` and `1234567`. To reproduce either, launch the unpacked native build with `--seed 42 --profile blind-42` or `--seed 1234567 --profile blind-1234567`. Use a fresh profile and note the chosen vow. If the mage dies, record where the experiment or journey ended and start a fresh mage in another profile.

Ask the player which source or instrument led to each decision. Record their explanation of the failure and the success in their own words, alongside the journal readings. For each pause that required a guess, record the step, clues already found, time spent and whether the observer supplied help. Move or revise any indispensable clue that a player could only have guessed, then repeat that stretch with someone unfamiliar with the revised build.

## Play the HTTPS release on physical devices

| Surface | Actions to observe |
| --- | --- |
| Desktop browser | Choose a vow, open and close the journal, checkpoint the worktable and resume the same mage in a fresh tab. |
| Touch browser | Turn and walk with touch, transfer a measured amount at the still, then assemble and cast with taps. Rotate the phone with the journal open and resume after closing the tab. |
| Seated headset | Enter VR. Look at the same instrument in both eyes, read a scale, select a nearby work surface and use the controller to assemble a spell. Walk with light and full stick pressure, then release it. Record readability and reachable selections with the seated height and reference space. Exit the session and reopen the saved journal with flat controls. |
| Standing headset | Repeat selection, turning and continuous walking at standing height. Note the controller pose and any loss of tracking when approaching the slate, still or worktable. |

On each surface write down the result, the first failed action if any, how to repeat it and the state after reopening. Take a screenshot of the worktable or journal when the device supports it. [Play the Pages release](https://stbange.github.io/zauberer/)

## Collect frame times

For a browser measurement, open the game with `?frames=1`. In the furnished tower and again at the parish bridge, settle the view and choose **Measure frames**. The control warms up for 12 callbacks and records 120 subsequent intervals. In VR, start a session in each location and hold that view for a few seconds. The game automatically records the first stable sample for each session. After exiting VR, choose **Save timings** to download the samples from that tab. The file gives p50, p95 and p99, the active raster and the WebXR reference space, eye buffers and refresh rate when the browser exposes it. Record the model and selected refresh rate yourself as well. The numbers describe browser and headset frame callbacks. [Open the frame recorder](https://stbange.github.io/zauberer/?frames=1)

For native reference measurements, prepare the seed 42 sites and run `tests/frame_profile.py` with `--raster 1280x720` on the physical desktop. Record both the tower and the ranked exterior under the same driver. The budgets are 16.7 ms at desktop 60 Hz, 33.3 ms on mobile and 11.1 ms on the reference Quest 3 at 90 Hz. Capture the feel of turning and the readability of the receiver and journal alongside the measurements. [Reference devices and benchmark commands](frame-measurements.md)

## Verify the previous deployment survives failed candidates

Download `Zauberer-WebAssembly` and `live-pages-qualification` from the passing workflow. Keep that exact distribution until the trials finish. Run `tests/published_game.py` against the public URL with the saved distribution, its revision and a new output path. Then dispatch the build twice on `main`, with `release_trial=coverage` and `release_trial=journey`.

The workflow should fail each time, while **Verify deliberate release rejection** should pass. Its report gives the failing job, skipped publication jobs and measured coverage or recorded game inputs. Run `tests/published_game.py` a second time with the original distribution. The URL, file count and SHA-256 tree digest should match the first report. Keep both reports with the two workflow links. [Workflow](https://github.com/stbange/zauberer/actions/workflows/game.yml)
