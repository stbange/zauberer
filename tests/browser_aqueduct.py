#!/usr/bin/env python3
"""Follow the Order expedition and identify its actual landscape draws in a stereo frame."""
import argparse
import asyncio
import hashlib
import json
import math
import os
from pathlib import Path
import shutil
import struct
import sys
import tempfile

from playwright.async_api import async_playwright
from test_casting import restore_checkpoint
from test_immersive import serve_package, state

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
from playtest import run_script

MODEL = "game/assets/realms/visual/order-land.glb"


def landscape(raw):
    json_size, = struct.unpack_from("<I", raw, 12)
    document = json.loads(raw[20:20 + json_size])
    binary = memoryview(raw)[28 + json_size:]
    primitive, = document["meshes"][0]["primitives"]

    def values(index):
        attr = document["accessors"][index]
        view = document["bufferViews"][attr["bufferView"]]
        components = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[attr["type"]]
        fmt = "<" + {5120: "b", 5121: "B", 5122: "h", 5123: "H", 5125: "I", 5126: "f"}[attr["componentType"]] * components
        size = struct.calcsize(fmt)
        stride = view.get("byteStride", size)
        start = view.get("byteOffset", 0) + attr.get("byteOffset", 0)
        return struct.iter_unpack(fmt, b"".join(binary[i:i + size] for i in range(start, start + attr["count"] * stride, stride)))

    indices = [i for i, in values(primitive["indices"])]
    vertices = list(zip(*(values(i) for i in primitive["attributes"].values()), strict=True))
    faces = set()
    for i in range(0, len(indices), 3):
        a, b, c = (vertices[k] for k in indices[i:i + 3])
        faces.add(min((a, b, c), (b, c, a), (c, a, b)))
    # The engine expands glTF indices to unsigned 32-bit integers on upload.
    uploaded = struct.pack(f"<{len(indices)}I", *indices)
    return {"bytes": len(raw), "vertices": len(vertices), "indices": len(indices),
            "repeated_triangles": len(indices) // 3 - len(faces),
            "index_sha256": hashlib.sha256(uploaded).hexdigest()}


def reach_order(dist, root):
    source = (ROOT / "game/tests/playtest.lua").read_text(encoding="utf-8")
    script = root / "order.lua"
    script.write_text('test_vow="rule"\n' + source + """
local follow=playtest_frame
function playtest_frame(frame)
    follow(frame)
    local mage=Interface.run
    if mage and mage.field.kind=="realm" and mage.field.axis=="order" then
        assert(Interface.flush())
        game.state.playtest_done=true
    end
end
function playtest_verify()
    assert(game.state.playtest_done and Interface.run.field.axis=="order")
end
""", encoding="utf-8")
    run_script(None, dist, 9078, script, root, "39000")
    return root / "saves"


FRAME = """async count => {
    virtualXR.tick(3);
    const proto=WebGL2RenderingContext.prototype, draw=proto.drawElementsInstanced;
    const passes=[];
    proto.drawElementsInstanced=function(mode,n,type,offset,instances) {
        if (mode===this.TRIANGLES && n===count && type===this.UNSIGNED_INT) {
            const indices=new Uint32Array(n);
            this.getBufferSubData(this.ELEMENT_ARRAY_BUFFER,offset,indices);
            const signature=crypto.subtle.digest("SHA-256",indices).then(bytes=>
                Array.from(new Uint8Array(bytes),v=>v.toString(16).padStart(2,"0")).join(""));
            passes.push({index_sha256:signature,instances,viewport:Array.from(this.getParameter(this.VIEWPORT)),
                shadow:this.getParameter(this.DRAW_BUFFER0)===this.NONE});
        }
        return draw.call(this,mode,n,type,offset,instances);
    };
    try { virtualXR.tick(1); } finally { proto.drawElementsInstanced=draw; }
    for (const pass of passes) pass.index_sha256=await pass.index_sha256;
    return {passes,pixels:virtualXR.pixels()};
}"""


async def observe(browser, dist, saves):
    source = (dist / MODEL).read_bytes()
    model = landscape(source)
    context = await browser.new_context(viewport={"width": 960, "height": 600})
    try:
        xr = Path(__file__).with_name("virtual_xr.js").read_text(encoding="utf-8")
        await context.add_init_script("window.__xrProfile={overlay:false,floor:true};\n" + xr)
        url = await serve_package(context, dist)
        page = await context.new_page()
        async with page.expect_response(url + MODEL) as transfer:
            await restore_checkpoint(page, url, saves)
        response = await transfer.value
        assert response.ok and await response.body() == source
        assert (await state(page))["place"] == "Order · The Hall of Measures"
        await page.locator("#vr").click()
        await page.wait_for_function("() => virtualXR.ready")
        view = await page.evaluate(FRAME, model["indices"])
        pixels = view["pixels"]
        assert min(pixels["range"]) > 20 and pixels["differentPixels"] > pixels["area"] * .005, pixels
        passes = [p for p in view["passes"] if p["index_sha256"] == model["index_sha256"]]
        eyes = [p["viewport"] for p in passes if not p["shadow"]]
        width = math.isqrt(pixels["area"])
        assert sorted(eyes) == [[0, 0, width, width], [width, 0, width, width]], passes
        assert sum(p["shadow"] for p in passes) == 1 and all(p["instances"] == 1 for p in passes), passes
        return {**model, "passes": passes, "stereo": pixels}
    finally:
        await context.close()


async def run(dist, out):
    with tempfile.TemporaryDirectory(prefix="zauberer-aqueduct-") as temporary:
        saves = reach_order(dist, Path(temporary))
        async with async_playwright() as api:
            browser = await api.chromium.launch(headless=True,
                executable_path=os.getenv("ZA_BROWSER") or shutil.which("chromium") or shutil.which("google-chrome"),
                args=["--no-sandbox", "--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"])
            try:
                report = await observe(browser, dist, saves)
            finally:
                await browser.close()
    assert report["repeated_triangles"] == 0, report
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"Order streamed {report['bytes']:,} bytes and drew {report['indices']//3:,} distinct triangles in each eye and the shadow map.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    for name in ("dist", "out"):
        parser.add_argument("--" + name, type=lambda p: Path(p).resolve(), required=True)
    asyncio.run(run(**vars(parser.parse_args())))
