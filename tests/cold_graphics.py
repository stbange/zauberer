"""Lose the actual GL context during shader compilation and verify the paid checkpoint survives."""
import re

from test_casting import restore_checkpoint
from test_immersive import state

PROBE = """
const getExtension=WebGL2RenderingContext.prototype.getExtension;
window.openingExtensions=[];
WebGL2RenderingContext.prototype.getExtension=function(name) {
    if(this.canvas.id==='canvas' && !document.getElementById('loading')?.hidden) {
        window.openingExtensions.push(name);
        // Model a driver reset when the application opts into this unused mode.
        if(name==='WEBGL_polygon_mode' && !this.isContextLost())
            getExtension.call(this,'WEBGL_lose_context')?.loseContext();
    }
    return getExtension.call(this,name);
};
if(sessionStorage.getItem('test.hold.hidden')) {
    Object.defineProperty(document,'visibilityState',{configurable:true,get:()=> 'hidden'});
}
const getContext=HTMLCanvasElement.prototype.getContext;
const surfaceKey='test.restoring.surface';
const recovering=JSON.parse(sessionStorage.getItem(surfaceKey)||'null');
if(recovering) {
    recovering.documents++;
    sessionStorage.setItem(surfaceKey,JSON.stringify(recovering));
    const compile=WebGL2RenderingContext.prototype.compileShader;
    WebGL2RenderingContext.prototype.compileShader=function(shader) {
        if(this.canvas.id==='canvas' && this.isContextLost()) {
            recovering.coldCompiles++;
            sessionStorage.setItem(surfaceKey,JSON.stringify(recovering));
        }
        return compile.call(this,shader);
    };
}
HTMLCanvasElement.prototype.getContext=function(type,...options) {
    if(this.id==='canvas' && /webgl/.test(type) && sessionStorage.getItem('test.deny.gl'))return null;
    const gl=getContext.call(this,type,...options);
    if(this.id==='canvas' && type==='webgl2' && gl && !window.firstRaster) {
        if(recovering && recovering.documents===1) {
            const extension=getExtension.call(gl,'WEBGL_lose_context');
            this.addEventListener('webglcontextlost',()=>{
                setTimeout(()=>extension.restoreContext(),350);
            },{once:true});
            extension.loseContext();
        }
        const fault=JSON.parse(sessionStorage.getItem('test.empty.raster')||'null');
        if(fault) {
            const now=Date.now();
            if(!fault.until)fault.until=now+2100;
            if(now<fault.until)getExtension.call(gl,'WEBGL_lose_context').loseContext();
            fault.samples.push([gl.drawingBufferWidth,gl.drawingBufferHeight]);
            sessionStorage.setItem('test.empty.raster',JSON.stringify(fault));
        }
        window.firstRaster=[gl.drawingBufferWidth,gl.drawingBufferHeight];
    }
    return gl;
};
const key='test.cold.graphics';
const plan=JSON.parse(sessionStorage.getItem(key) || 'null');
if(plan) {
    plan.documents++;
    sessionStorage.setItem(key,JSON.stringify(plan));
    const compile=WebGL2RenderingContext.prototype.compileShader;
    let attempted=false;
    WebGL2RenderingContext.prototype.compileShader=function(shader) {
        if(!attempted && plan.losses<plan.limit){
            attempted=true;
            const loss=this.getExtension('WEBGL_lose_context');
            if(!loss)throw Error('No graphics-loss extension');
            plan.losses++;
            sessionStorage.setItem(key,JSON.stringify(plan));
            loss.loseContext();
        }
        return compile.call(this,shader);
    };
}
"""

async def restoring_surface(page):
    await page.evaluate("sessionStorage.setItem('test.restoring.surface',JSON.stringify({documents:0,coldCompiles:0}))")
    await page.reload(wait_until="commit")
    await page.wait_for_function("""() => window.firstRaster && (document.querySelector('#loading')?.hidden===true ||
        document.querySelector('#retry')?.hidden===false)""", timeout=90000)
    observation=await page.evaluate("""() => {
        const result=JSON.parse(sessionStorage.getItem('test.restoring.surface'));
        sessionStorage.removeItem('test.restoring.surface');
        const gl=document.querySelector('#canvas').getContext('webgl2');
        return {...result,first:window.firstRaster,restored:[gl.drawingBufferWidth,gl.drawingBufferHeight],
            engineOwnsSurface:Module.GL?.currentContext?.GLctx===gl};
    }""")
    assert observation["documents"]==1 and observation["coldCompiles"]==0, observation
    assert observation["first"]==[0,0] and min(observation["restored"])>0 and observation["engineOwnsSurface"], observation
    assert await page.locator("#loading").is_hidden()
    return observation


async def cold_graphics(browser, url, saves):
    mobile = browser.browser_type.name != "firefox"
    context = await browser.new_context(viewport={"width": 390, "height": 844}, is_mobile=mobile,
                                        has_touch=mobile, device_scale_factor=3)
    try:
        await context.add_init_script(PROBE)
        page = await context.new_page()
        await restore_checkpoint(page, url, saves, "Inspect the worktable")
        raster = await page.evaluate("window.firstRaster")
        assert raster and raster[0]*raster[1] <= 265000, ("first WebGL allocation", raster)
        extensions = await page.evaluate("Array.from(new Set(window.openingExtensions))")
        assert "WEBGL_polygon_mode" not in extensions, ("unused polygon mode enabled at startup", extensions)

        async def inspect():
            if mobile:
                await page.locator("#touch-use").tap()
            else:
                await page.get_by_role("button", name="Inspect the worktable", exact=True).click()
            return await state(page)

        await inspect()
        await page.get_by_role("button", name="Charge the tile with a log", exact=True).click()
        expected = await state(page)
        # Hold a background document after its save is mounted, then let the player show it.
        await page.evaluate("sessionStorage.setItem('test.hold.hidden','1')")
        await page.reload(wait_until="domcontentloaded")
        await page.wait_for_function("() => window.Module?.FS?.analyzePath('/profile/saves/living_a.engb').exists",polling=100)
        assert await page.evaluate("() => document.visibilityState==='hidden' && !window.firstRaster")
        await page.evaluate("""() => {sessionStorage.removeItem('test.hold.hidden');delete document.visibilityState;
            document.dispatchEvent(new Event('visibilitychange'))}""")
        await page.wait_for_function("() => document.querySelector('#loading')?.hidden===true",timeout=90000)

        surface=await restoring_surface(page)
        assert (await inspect())["body"]==expected["body"]

        # A resetting device can supply a context whose drawing buffer is already zero at creation.
        await page.evaluate("sessionStorage.setItem('test.empty.raster',JSON.stringify({samples:[]}))")
        await page.reload(wait_until="commit")
        await page.wait_for_function("""() => JSON.parse(sessionStorage.getItem('test.empty.raster')).samples.length>=2 &&
            (document.querySelector('#loading')?.hidden===true || document.querySelector('#retry')?.hidden===false)""",
            polling=100,timeout=90000)
        samples=await page.evaluate("JSON.parse(sessionStorage.getItem('test.empty.raster')).samples")
        assert samples==[[0,0],raster] and await page.locator("#loading").is_hidden(), samples
        resumed=await inspect()
        assert resumed["body"]==expected["body"] and resumed["revision"]==expected["revision"]
        await page.evaluate("sessionStorage.removeItem('test.empty.raster')")
        documents = []
        for limit in (1, 4):
            await page.evaluate("""limit=>sessionStorage.setItem('test.cold.graphics',
                JSON.stringify({documents:0,losses:0,limit}))""", limit)
            await page.reload(wait_until="commit")
            await page.wait_for_function("""() => {
                const plan=JSON.parse(sessionStorage.getItem('test.cold.graphics'));
                return plan.documents>=2 && (document.querySelector('#loading')?.hidden===true ||
                                              document.querySelector('#retry')?.hidden===false);
            }""", timeout=90000)
            after = await page.evaluate("JSON.parse(sessionStorage.getItem('test.cold.graphics'))")
            assert after["documents"] == 2 and after["losses"] == min(2, limit), after
            if limit > 1:
                assert await page.locator("#retry").is_visible()
                assert "3D view" in await page.locator("#load-label").inner_text()
                await page.wait_for_timeout(1500)
                assert await page.evaluate("JSON.parse(sessionStorage.getItem('test.cold.graphics')).documents") == 2
                await page.evaluate("""() => {const k='test.cold.graphics',p=JSON.parse(sessionStorage.getItem(k));
                    p.limit=p.losses;sessionStorage.setItem(k,JSON.stringify(p))}""")
                await page.locator("#retry").click()
            await page.wait_for_function("() => document.querySelector('#loading')?.hidden===true", timeout=90000)
            current = await inspect()
            assert current["revision"] == expected["revision"] and current["body"] == expected["body"], (current, expected)
            documents.append(await page.evaluate("JSON.parse(sessionStorage.getItem('test.cold.graphics')).documents"))
        assert documents == [2, 3], documents
        await page.evaluate("sessionStorage.setItem('test.deny.gl','1')")
        await page.reload(wait_until="commit")
        await page.locator("#retry").wait_for(state="visible", timeout=90000)
        assert "WebGL 2" in await page.locator("#load-label").inner_text()
        await page.evaluate("sessionStorage.removeItem('test.deny.gl')")
        await page.locator("#retry").click()
        await page.wait_for_function("() => document.querySelector('#loading')?.hidden===true", timeout=90000)
        restored = await inspect()
        assert restored["body"] == expected["body"] and restored["revision"] == expected["revision"]
        losses = []
        if browser.browser_type.name == "webkit":
            losses = await page.evaluate("() => JSON.parse(sessionStorage.getItem('test.opening.losses') || '[]')")
            assert len(losses) >= 2 and all(row["raster"] == raster for row in losses[-2:]), losses
        return {"creation_raster": raster, "opening_extensions": extensions, "cold_documents": documents,
                "reset_rasters": samples, "restored_surface":surface, "hidden_allocation": False,
                "lost_contexts": losses,
                "cold_recovered_revision": expected["revision"],
                "recovered_tile_kj": float(re.search(r"([0-9.]+) kJ", restored["body"])[1])}
    finally:
        await context.close()
