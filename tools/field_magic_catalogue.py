#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Render the sorted player catalogue from the same observable laws the game loads."""
import argparse
import json
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "docs/expanded-magic.md"

CRAFT = {
    "tare": "Zero the balance against the current weight", "pressure": "Raise the still's working pressure by {m} kPa",
    "clean": "Empty the worktable batch and receivers", "shade": "Open the sight hood over the glass",
    "flask": "Change the condenser jacket's heat by {m:+} J", "binder": "Convert one chalk measure into binder",
    "emberseed": "Refine a common emberseed into a fine one", "frostsalt": "Refine common frostsalt into a fine measure",
    "preserve": "Suspend ageing in the selected specimen drawer for {m} s", "kettle": "Change the test vessel's heat by {m:+} J",
    "repair": "Restore the linkage and recover up to {m} wear cycle(s)", "pot": "Transfer {m:,} J to the kitchen pot",
    "draft": "Set the chimney draft", "pump": "Set and engage the cistern pump", "shake": "Shake the mixed batch {m} time(s)",
    "reclaim": "Transfer up to {m:,} J of energy from the vessel to the tile", "cell": "Put up to {m:,} J into the workshop cell",
}
HEAL = {"drink": "Apply the hydration from {m} g of water", "food": "Apply the nutrition from {m} g of food",
        "exposure": "Reduce current cold exposure by up to {m} points", "warmth": "Raise effective temperature by {t:g} °C",
        "scald": "Shorten an active scald recovery by up to {m:,} s", "strain": "Shorten a strain recovery by up to {m:,} s",
        "support": "Support an injury for {m:,} s", "heal": "Reduce injury time by up to {m:,} s and restore some integrity"}
SENSE = {"charge": "Read the tile's stored charge", "tracks": "Read time left on a recent route, adjusted for concealed traces",
         "realm": "Read the region's Magic-axis influence", "witness": "Count nearby people within {m} m",
         "presence": "Count nearby bodies within {m} m", "load": "Measure carried mass", "circle": "Count reached steps of the ritual slate",
         "mood": "Read the glassmaker's current goodwill", "forecast": "Read the temperature forecast {m:,} s ahead",
         "grade": "Read the material grade of the current batch", "linkage": "Read remaining linkage cycles",
         "well": "Measure reserves in the cistern", "exposure": "Read current cold exposure", "oath": "Count recorded expedition events",
         "rain": "Read the local precipitation change", "fog": "Measure visibility through local fog",
         "wind": "Measure the local wind", "kettle": "Read the test vessel's temperature", "sun": "Measure solar altitude",
         "terrain": "Check whether the next {m} m are clear"}
TRAVEL = {"flight": "Fly over open ground and water, starting at {b} m with up to {m} m of lift",
          "grip": "Increase pace by {m} steps of 10%", "span": "Cross water at ground level",
          "pace": "Increase pace by {m}%", "fall": "Soften a lapse of magical lift",
          "load": "Reduce effective carried weight by {kg:g} kg", "mark": "Store the current position for a return working",
          "return": "Return to the most recent valid mark in the same scene"}
WEATHER = {"air": "Change effective air temperature by {m:+} °C", "wind": "Change local wind by {t:+g} m/s",
           "rain": "Change local precipitation by {m:+} mm/h", "snow": "Set snowfall intensity to {m}%",
           "fog": "Change local fog by {m:+} points", "cloud": "Change cloud cover by {m:+} points"}
OTHER = {"keep": "Preserve the selected specimen for at least {m:,} s", "echo": "Recall expedition event {m} from the end of the route log",
         "breathe": "Give an injury {m:,} s of support", "window": "Raise effective air temperature here by {m} °C",
         "debt": "Move {m} mm/h of rain here from the associated site", "shade": "Change cloud cover by {m:+} points",
         "warm": "Change effective temperature by {t:+g} °C", "coal": "Admit {m} W at the tower hearth",
         "repair": CRAFT["repair"], "recheck": "Recall the last measured field result"}


def effect_lists():
    lua = os.getenv("ZA_LUA") or shutil.which("lua5.1") or "lua"
    read = """
for line in io.lines('game/scripts/modules.list') do
    if line~='' and line:sub(1,1)~='#' then assert(loadfile('game/'..line))() end
end
print(Codec.json({groups=FieldMagicCatalogue,entries=FieldMagic.ordered,profiles=FieldMagic.profiles}))
"""
    data = json.loads(subprocess.check_output([lua, "-"], input=read, text=True, cwd=ROOT))
    text = {}
    for catalogue in sorted((ROOT / "game/locales").glob("en-field*.json")):
        text.update(json.loads(catalogue.read_text(encoding="utf-8")))
    return data, text


def describe(effect, text, profiles):
    op, key = effect["op"], effect["channel"]
    m, b = effect["magnitude"], effect["extent"]
    if op == "impact":
        names = {"heat": "Thermal", "spark": "Electrical", "force": "Force", "frost": "Frost",
                 "light": "Light", "sound": "Resonant", "void": "Shadow"}
        outcome = f"{names[key]} impact with nominal strength {m}"
        if b > 0:
            outcome += f" and a {b} m burst around the impact"
        if b < 0:
            outcome += f" and a secondary strike within {-b} m"
        return outcome
    if op == "ward":
        hazard = "incoming impacts in any channel" if key == "all" else key
        return f"Up to {m} {'intervention' if m == 1 else 'interventions'} against {hazard}"
    if op == "veil":
        channel = "sight, sound and tracks" if key == "presence" else key
        return f"Suppress detection by {channel} by {m}%"
    if op == "social":
        return f"Give the sighted person {m} temporary points of {key}"
    if op == "call":
        orders = ", ".join(text["field.order." + order].lower() for order in profiles[key]["orders"])
        role = {"engine": "apparatus operator", "river": "water bearer", "hearth": "hearth tender",
                "weather": "weather watcher", "light": "light bearer"}.get(key, key)
        article = "an" if role[0] in "aeiou" else "a"
        return f"Bind {article} {role} with strength {m} and {b * 120} reserve. Orders include {orders}"
    formats = {"craft": CRAFT, "sense": SENSE, "vital": HEAL, "travel": TRAVEL, "weather": WEATHER, "other": OTHER}
    if op == "craft" and key == "draft":
        return "Open the chimney draft" if m else "Close the chimney draft"
    return formats[op][key].format(m=m, b=b, t=m / 10, kg=m / 4)


def generate():
    data, text = effect_lists()
    entries = {entry["id"]: entry for entry in data["entries"]}
    assert len(entries) == len(data["entries"]) >= 300
    lines = ["# The field arts", "",
             f"The ledger contains **{len(entries)} workings in {len(data['groups'])} schools**. "
             "Recipes vary by campaign. The table gives their nominal outcomes. An impact can vary with the target, "
             "and a working can be interrupted by cover, scarce supplies or an incompatible subject.", "",
             "Open **Journal → Field arts ledger**. Follow the two sources listed for each school to copy its recipes. "
             "Look toward an intended target before opening the spell composer. "
             "A servant’s orders and controls for altitude are in **Flight and servants**. "
             "Measure conditions and collect rainwater under **Local weather and catchment**.", "",
             "These workings use familiar fantasy families such as fireballs, wards and summoned companions. "
             "Zauberer’s own workings include linked rain, calibrated instruments and servants with measured cargo.", ""]
    title = lambda group: text["field.school." + group["id"]]
    name = lambda entry: text["field.effect." + entry["id"]]
    for group in sorted(data["groups"], key=lambda g: title(g).casefold()):
        lines.extend([f"## {title(group)}", "",
                      f"Copy the leaves from {text['field.source.' + group['first']]} and {text['field.source.' + group['second']]}. "
                      "Each leaf gives two steps of the procedures.", "",
                      "| Working | Outcome | Reach | Duration |",
                      "| --- | --- | ---: | ---: |"])
        for entry in sorted((entries[row[0]] for row in group["effects"]), key=lambda e: name(e).casefold()):
            distance = f"{entry['reach_mm'] / 1000:g} m" if entry["reach_mm"] else "Local"
            duration = f"{entry['duration_s']:,} s" if entry["duration_s"] else "One action"
            outcome = describe(entry, text, data["profiles"])
            lines.append(f"| {name(entry)} | {outcome} | {distance} | {duration} |")
        lines.append("")
    lines.append("[Original experimental effects](magical-effects.md) · "
                 "[OpenSpec implementation](../openspec/changes/expand-field-magic/tasks.md)")
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    rendered = generate()
    if args.check:
        if OUTPUT.read_text(encoding="utf-8") != rendered:
            raise SystemExit("Run tools/field_magic_catalogue.py to refresh docs/expanded-magic.md")
    else:
        OUTPUT.write_text(rendered, encoding="utf-8")
    rows = sum(line.startswith("| ") and not line.startswith(("| Working |", "| --- |"))
               for line in rendered.splitlines())
    print(f"{rows} field workings listed")


if __name__ == "__main__":
    main()
