/* MIT. Browser controls send the same numbered choices as the native HUD. */
"use strict";
const byId = id => document.getElementById(id);
const canvas = byId("canvas");
const resumeLook = byId("resume-look");
const newGameButton = byId("new-game"), newGameDialog = byId("new-game-dialog");
const seedField = byId("world-seed"), seedError = byId("seed-error");
const coarse = matchMedia("(pointer: coarse)").matches || navigator.maxTouchPoints > 0;
if (coarse) document.body.classList.add("touch");
let language = {}, ready = false, current = null, previous = "", flushChain = Promise.resolve();
let failure = false, muted = false, graphicsLost = false;
let checkpointProfile = () => {};
const lifetime = new AbortController();
const realmRoot = "game/assets/realms/visual/";
const realmPaths = new Map();
let transfer = null;
const word = key => language[key] || key;
const game = (name, type, types, args) => Module.ccall(name,type,types,args);

function report(message) {
    failure = true;
    if (newGameDialog.open) newGameDialog.close();
    updateFlatControls();
    byId("loading").hidden = false;
    byId("load-label").textContent = message;
    byId("progress").hidden = true;
    byId("retry").hidden = false;
}
const graphicsRetryKey="zauberer.cold-graphics-retry";
let coldLoss=false, coldRetryPending=false, restartTimer=0, reloading=false, preparingSurface=false;
function resetGraphicsRetry() {
    try {sessionStorage.removeItem(graphicsRetryKey)} catch {}
}
function claimGraphicsRetry() {
    try {
        if (sessionStorage.getItem(graphicsRetryKey)) return false;
        sessionStorage.setItem(graphicsRetryKey,"1");
        return true;
    } catch {return false}
}
function reopen() {
    if (reloading || lifetime.signal.aborted) return;
    reloading=true;clearTimeout(restartTimer);location.reload();
}
byId("retry").onclick = () => {resetGraphicsRetry();reopen()};

function command(index) {
    if (!ready || failure) return false;
    const changed = Boolean(Module._za_choose(index));
    if (changed) resetGraphicsRetry();
    refresh();
    return changed;
}
function setButtons(container, labels, focus, choose = command) {
    const signature = JSON.stringify(labels);
    if (container.dataset.labels !== signature) {
        container.replaceChildren();
        labels.forEach((label,i) => {
            const button = document.createElement("button");
            button.type = "button"; button.textContent = label;
            button.addEventListener("click", () => choose(i + 1));
            container.append(button);
        });
        container.dataset.labels = signature;
    }
    Array.from(container.children).forEach((b,i) => b.classList.toggle("active",i+1===focus));
}
function canResumeLook() {
    return typeof canvas.requestPointerLock === "function"
        && ready && !failure && !coarse && current?.mode === "walk"
        && !byId("credits-dialog").open && !newGameDialog.open && !window.ZaubererXR.immersive?.();
}
function canStartNewGame() {
    return ready && !failure && typeof Module._za_new_game === "function" && !window.ZaubererXR.immersive?.();
}
function updateFlatControls() {
    const locked = document.pointerLockElement === canvas;
    const walking = canResumeLook();
    resumeLook.hidden = !walking || locked;
    if (locked && !walking) document.exitPointerLock();
    newGameButton.hidden = !canStartNewGame();
}
async function lockMouseLook() {
    if (!canResumeLook()) return;
    canvas.focus({preventScroll:true});
    if (document.pointerLockElement) return;
    try { await canvas.requestPointerLock(); }
    catch { updateFlatControls(); }
}
function refresh() {
    if (!ready) return;
    const text = Module.UTF8ToString(Module._za_snapshot());
    if (!text || text === previous) {
        updateFlatControls();
        return;
    }
    const s = JSON.parse(text);
    const opened = !current || s.mode !== current.mode || s.title !== current.title;
    previous = text; current = s;
    byId("hint").textContent = s.hint && coarse ? word("help.touch") : s.hint;
    byId("folio").hidden = !s.panel;
    byId("folio").classList.toggle("at-gauge",["gauge","proof","circle","glyphs","slate","slate_socket","star_sight","star_hour","star_dec","moon_staff","moon_sky","moon_table","monochord","ink_stripboard","ink_settings","ink_glass","vellum","glasswright","glass_angles","glass_mount"].includes(s.mode));
    byId("field").hidden = s.panel;
    byId("reticle").hidden = s.panel;
    byId("touch-use").hidden = !coarse || s.mode !== "walk";
    const busy = s.mode === "working" || s.mode === "terrain";
    byId("map").hidden = byId("journal").hidden = !s.alive || busy;
    byId("help").hidden = byId("back").hidden = busy || s.mode === "death";
    const chart=byId("survey-map");
    chart.hidden=!s.map;
    if (s.map) drawSurvey(chart.getContext("2d"),s.map,0,0,chart.width,chart.height);
    document.body.classList.toggle("walk",!s.panel);
    byId("place").textContent = byId("field-place").textContent = s.place;
    byId("title").textContent = byId("field-title").textContent = s.title;
    byId("body").textContent = s.body;
    byId("status").textContent = s.status; byId("notice").textContent = s.notice;
    setButtons(byId("choices"),s.panel?s.options:[],s.focus);
    const inspect = byId("field-choices");
    const inspectLabel = s.options[0] || word("web.interact");
    setButtons(inspect,s.mode==="walk"?[inspectLabel]:[],0,() => command(-1));
    const inspectButton = inspect.firstElementChild;
    if (inspectButton) {
        inspectButton.setAttribute("aria-label",inspectLabel);
        inspectButton.setAttribute("aria-keyshortcuts","E");
    }
    if (opened) byId("folio").scrollTop = 0;
    if (s.terrain && !s.terrain.failed) requestTerrain(s.terrain);
    else if (!s.terrain) transfer = null;
    updateFlatControls();
}
function keyChoice(event) {
    if (newGameDialog.open) {
        // Keep text entry in the form while letting SDL observe key releases.
        if (event.type === "keydown") event.stopImmediatePropagation();
        return;
    }
    if (!ready || failure || event.ctrlKey || event.altKey || event.metaKey || byId("credits-dialog").open) return;
    if (event.code === "KeyL" && canResumeLook()) {
        event.preventDefault();
        event.stopImmediatePropagation();
        if (event.type === "keydown" && !event.repeat) lockMouseLook();
        return;
    }
    if (!current.panel && (event.code==="PageUp" || event.code==="PageDown")) {
        event.preventDefault();event.stopImmediatePropagation();
        if(event.type==="keydown")Module._za_look(0,event.code==="PageUp"?-15:15);
        return;
    }
    const global={Escape:-2, KeyJ:-3, KeyM:-8, F2:-4};
    const panel={ArrowUp:-5, ArrowDown:-6, Enter:-7, NumpadEnter:-7};
    const index=global[event.code] ?? (current.panel ? panel[event.code] : event.code==="KeyE" ? -1 : undefined);
    if (index===undefined || (index===-7 && event.target.closest?.("button,a"))) return;
    event.preventDefault();event.stopImmediatePropagation();
    if(event.type==="keydown" && (!event.repeat || index===-5 || index===-6)){
        if (index === -2 && current.mode === "walk" && document.pointerLockElement === canvas) {
            document.exitPointerLock();
            return;
        }
        const moving = index===-5 || index===-6;
        if (moving) canvas.focus({preventScroll:true});
        if (command(index) && moving) {
            byId("choices").children[current.focus-1]?.scrollIntoView({block:"nearest",inline:"nearest"});
        }
    }
}
window.addEventListener("keydown",keyChoice,true);
window.addEventListener("keyup",keyChoice,true);
byId("map").onclick = () => command(-8);
byId("journal").onclick = () => command(-3);
byId("help").onclick = () => command(-4);
byId("back").onclick = () => command(-2);
byId("touch-use").onclick = () => command(-1);
byId("credits").onclick = () => {
    byId("credits-dialog").showModal();
    updateFlatControls();
};
byId("credits-dialog").addEventListener("close", updateFlatControls);
newGameButton.onclick = () => {
    if (!canStartNewGame()) return;
    seedField.value = current.draft_seed ?? "";
    seedError.hidden = true;
    seedField.removeAttribute("aria-invalid");
    const saved = typeof current.world_seed === "number";
    const currentSeed = byId("current-seed");
    currentSeed.hidden = byId("replace-campaign").hidden = !saved;
    if (saved) currentSeed.textContent = word("web.current_seed").replace("%d", current.world_seed);
    releasePad();
    touchLook = null;
    Module.pauseMainLoop();
    newGameDialog.showModal();
    updateFlatControls();
};
byId("cancel-new-game").onclick = () => newGameDialog.close();
newGameDialog.addEventListener("close", () => {
    if (ready && !failure && !graphicsLost) Module.resumeMainLoop();
    updateFlatControls();
});
seedField.addEventListener("input", () => {
    seedError.hidden = true;
    seedField.removeAttribute("aria-invalid");
});
byId("new-game-form").addEventListener("submit", event => {
    event.preventDefault();
    if (!canStartNewGame()) return;
    const value = seedField.value.trim();
    const seed = value === "" ? -1 : Number(value);
    if (value !== "" && (!/^[0-9]+$/.test(value) || seed > 1000000000)) {
        seedField.setAttribute("aria-invalid", "true");
        seedError.textContent = word("web.seed_invalid");
        seedError.hidden = false;
        seedField.focus();
        return;
    }
    checkpointProfile();
    if (failure) return;
    if (!Module._za_new_game(seed)) {
        seedError.textContent = word("web.new_game_failed");
        seedError.hidden = false;
        return;
    }
    resetGraphicsRetry();
    newGameDialog.close();
    refresh();
});
byId("sound").onclick = () => {
    if (!ready) return;
    muted = !muted; Module._za_mute(muted ? 1 : 0);
    byId("sound").setAttribute("aria-pressed", String(!muted));
    byId("sound").textContent = word(muted?"web.unmute":"web.sound");
};
document.addEventListener("pointerlockchange", () => {
    if (ready) Module._eng_web_set_mouse_lock_state(document.pointerLockElement===canvas?1:0);
    updateFlatControls();
});
// SDL receives pointerdown before click. Keep the unlocked press out of its Inspect binding.
canvas.addEventListener("pointerdown", event => {
    if (event.pointerType === "mouse" && event.button === 0 && canResumeLook() && document.pointerLockElement !== canvas)
        event.stopImmediatePropagation();
}, true);
canvas.addEventListener("click", event => { if (event.button === 0) lockMouseLook(); });
resumeLook.onclick = lockMouseLook;
function held(direction,down) {
    if (ready) game("eng_web_inject_action",null,["string","number"],[direction,down?1:0]);
}
const pad=byId("touchpad"), knob=pad.querySelector("i");
let pointer=null;
function movePad(event) {
    if(event.pointerId!==pointer) return;
    const r=pad.getBoundingClientRect();
    const x=Math.max(-1,Math.min(1,(event.clientX-r.left-r.width/2)/(r.width/2)));
    const y=Math.max(-1,Math.min(1,(event.clientY-r.top-r.height/2)/(r.height/2)));
    knob.style.transform="translate("+x*95+"%,"+y*95+"%)";
    held("left",x<-.23);held("right",x>.23);held("up",y<-.23);held("down",y>.23);
}
function releasePad() {
    pointer=null; knob.style.transform="";
    ["left","right","up","down"].forEach(v=>held(v,false));
}
pad.onpointerdown=e=>{pointer=e.pointerId;pad.setPointerCapture(pointer);movePad(e)};
pad.onpointermove=movePad;pad.onpointerup=releasePad;pad.onpointercancel=releasePad;
window.addEventListener("blur",releasePad);
let touchLook=null;
// SDL also interprets a finger on the right of its canvas as Fire. Let the
// phone's Look drag and Interact button own these touches independently.
function touchCamera(event) {
    if (!coarse || event.pointerType!=="touch" || event.target!==canvas) return;
    event.preventDefault();
    event.stopImmediatePropagation();
    if (event.type==="pointerdown") {
        if (ready && !current.panel && !touchLook) {
            touchLook={id:event.pointerId,x:event.clientX,y:event.clientY};
            canvas.setPointerCapture(event.pointerId);
        }
    } else if (touchLook && touchLook.id===event.pointerId) {
        if (event.type==="pointermove") {
            Module._za_look((event.clientX-touchLook.x)*.19,(event.clientY-touchLook.y)*.19);
            touchLook.x=event.clientX;touchLook.y=event.clientY;
        } else touchLook=null;
    }
}
for (const type of ["pointerdown","pointermove","pointerup","pointercancel"])
    window.addEventListener(type,touchCamera,{capture:true,passive:false});

async function fetchOK(relative) {
    const response = await fetch(relative,{cache:"no-cache",signal:lifetime.signal});
    if(!response.ok) throw new Error(relative+" ("+response.status+")");
    return response;
}
async function installFile(path,existing) {
    const data=existing || new Uint8Array(await (await fetchOK(path)).arrayBuffer());
    if (lifetime.signal.aborted || graphicsLost) throw new Error("Page suspended");
    Module.FS.mkdirTree("/"+path.slice(0,path.lastIndexOf("/")));
    Module.FS.writeFile("/"+path,data);
}
async function together(paths,load) {
    let cursor=0;
    const results=await Promise.allSettled(Array.from({length:Math.min(8,paths.length)},async()=>{
        while(cursor<paths.length) await load(paths[cursor++]);
    }));
    const failed=results.find(result=>result.status==="rejected");
    if (failed) throw failed.reason;
}
async function loadFiles(startupData) {
    const manifest=await (await fetchOK("manifest.json")).json();
    const deferred=new Set(manifest.realm_models || []);
    for(const path of manifest.files){
        if(path.startsWith(realmRoot) && path.endsWith(".glb"))
            realmPaths.set(path.slice(realmRoot.length,-4),path);
    }
    const first=manifest.files.filter(path=>!deferred.has(path));
    let done=0;
    await together(first,async path=>{
        await installFile(path,startupData.get(path));
        byId("progress").value=++done/first.length;
    });
    Module._za_set_realm_streaming(deferred.size>0 ? 1 : 0);
}
async function requestTerrain(job) {
    const key=JSON.stringify([job.names,job.attempt]);
    if (key===transfer?.key) return;
    const request={key};
    transfer=request;
    const fs=Module.FS;
    try {
        if (job.invalid) {
            const damaged=realmPaths.get(job.invalid);
            if (damaged && fs.analyzePath("/"+damaged).exists) fs.unlink("/"+damaged);
        }
        await together(job.names,async name=>{
            const path=realmPaths.get(name);
            if (!path) throw new Error("Unlisted realm model "+name);
            if (!fs.analyzePath("/"+path).exists) await installFile(path);
        });
        if (request===transfer && ready && !lifetime.signal.aborted && !graphicsLost) Module._za_realm_models_ready(1);
    } catch(error) {
        if (request===transfer && ready && !lifetime.signal.aborted && !graphicsLost) {
            console.warn("[Zauberer]",error.message);
            Module._za_realm_models_ready(0);
        }
    }
    if (ready && request===transfer) refresh();
}
function encodeSave(bytes) {
    let text="";
    for(let i=0;i<bytes.length;i+=8192) text+=String.fromCharCode(...bytes.subarray(i,i+8192));
    return btoa(text);
}
function decodeSave(text) {
    return Uint8Array.from(atob(text), ch=>ch.charCodeAt(0));
}
async function mountProfile() {
    const fs=Module.FS;
    fs.mkdirTree("/profile");
    fs.mount(Module.IDBFS,{},"/profile");
    const sync=fs.syncfs.bind(fs);
    await new Promise((resolve,reject)=>sync(true,err=>err?reject(err):resolve()));
    const persist = populate => new Promise((resolve,reject)=>sync(populate,err=>err?reject(err):resolve()));
    // Coalesce requests and serialize IDBFS transactions. A terminal record is
    // also persisted synchronously so an immediate closed tab cannot resurrect it.
    const graveKey="zauberer.ended", recoveryKey="zauberer.checkpoint", paperKey="zauberer.journal";
    const root="/profile/saves/";
    const isLeaf=name=>/^paper_[0-9]+_[0-9]+_[0-9]+_[0-9a-f]{8}[.]engb$/.test(name);
    fs.mkdirTree(root);
    const durableLeaves=new Set(fs.readdir(root).filter(isLeaf));
    const markers=JSON.parse(localStorage.getItem(graveKey)||"{}");
    const recovery=localStorage.getItem(recoveryKey);
    if(recovery)fs.writeFile(root+"living_recovery.engb",decodeSave(recovery));
    const savedLeaves=JSON.parse(localStorage.getItem(paperKey)||"{}");
    for(const [name,text] of Object.entries(savedLeaves))
        if(isLeaf(name) && !durableLeaves.has(name))fs.writeFile(root+name,decodeSave(text));
    for (const [name,bytes] of Object.entries(markers))
        if(/^ended_[0-9_]+\.engb$/.test(name)) fs.writeFile("/profile/saves/"+name,Uint8Array.from(bytes));
    fs.syncfs=(populate,callback)=>{
        if(typeof populate==="function"){callback=populate;populate=false}
        const writing=[];
        try {
            let changed=false;
            for(const name of fs.readdir(root)){
                if(isLeaf(name) && !durableLeaves.has(name)) writing.push(name);
                if(/^ended_[0-9_]+\.engb$/.test(name)&&!markers[name]){
                    markers[name]=Array.from(fs.readFile("/profile/saves/"+name));changed=true;
                }
            }
            if(changed)localStorage.setItem(graveKey,JSON.stringify(markers));
        } catch(err){report(word("web.storage"));if(callback)callback(err);return}
        flushChain=flushChain.then(async()=>{
            await persist(Boolean(populate));
            for(const name of writing)durableLeaves.add(name);
        });
        flushChain.then(()=>callback?.(null),err=>{report(word("web.storage"));callback?.(err)});
    };
    return ()=>{
        if(!ready || failure || !Module._za_checkpoint())return;
        const screen=JSON.parse(Module.UTF8ToString(Module._za_snapshot()));
        if(!screen.revision)return;
        const slot=screen.checkpoint_slot;
        if(!["living_a","living_b","living_recovery"].includes(slot))return;
        try {
            const leaves={};
            for(const name of fs.readdir(root)){
                if(isLeaf(name) && !durableLeaves.has(name))leaves[name]=encodeSave(fs.readFile(root+name));
            }
            // Each immutable journal leaf must be recoverable before the checkpoint naming it.
            if(Object.keys(leaves).length)localStorage.setItem(paperKey,JSON.stringify(leaves));
            else localStorage.removeItem(paperKey);
            localStorage.setItem(recoveryKey,encodeSave(fs.readFile(root+slot+".engb")));
        } catch(error){report(word("web.storage"))}
    };
}

// A page retained by browser history must reacquire its save lock before it can run again.
function suspendGame() {
    if (!ready) return;
    releasePad();
    touchLook=null;
    checkpointProfile();
    ready=false;
    updateFlatControls();
    Module.pauseMainLoop();
    window.ZaubererXR.suspend?.();
}
const departure = new Promise(resolve => window.addEventListener("pagehide", event => {
    suspendGame();
    lifetime.abort();
    clearTimeout(restartTimer);
    // A cached document can outlive its renderer. The browser frees a discarded document's context itself.
    if (event.persisted) {
        const gl=Module?.GL?.currentContext?.GLctx;
        if (gl && !gl.isContextLost()) gl.getExtension("WEBGL_lose_context")?.loseContext();
    }
    resolve();
}, {once:true}));
function reopenWarmRenderer() {
    if (!reloading && !lifetime.signal.aborted && document.visibilityState==="visible" && claimGraphicsRetry()) reopen();
}
function scheduleGraphicsReopen() {
    if (!graphicsLost || lifetime.signal.aborted || reloading) return;
    clearTimeout(restartTimer);
    if (document.visibilityState!=="visible") return;
    if (!coldLoss) restartTimer=setTimeout(reopenWarmRenderer,2500);
    else if (coldRetryPending) restartTimer=setTimeout(reopen,3000);
}
document.addEventListener("visibilitychange", () => {
    if (document.visibilityState==="hidden") checkpointProfile();
    scheduleGraphicsReopen();
});
window.addEventListener("pageshow", event => {
    if (event.persisted) location.reload();
});
function lostGraphics() {
    if (lifetime.signal.aborted || graphicsLost) return;
    coldLoss=!ready;
    graphicsLost=true;
    if (coldLoss) Module.pauseMainLoop?.();
    else suspendGame();
    if (coldLoss && claimGraphicsRetry()) {
        byId("load-label").textContent=word("web.reopening");
        byId("progress").hidden=true;
        byId("retry").hidden=true;
        coldRetryPending=true;
        scheduleGraphicsReopen();
        return;
    }
    report(word(coldLoss?"web.graphics_start_lost":"web.graphics_lost"));
    scheduleGraphicsReopen();
}
function bootError(error) {
    if (lifetime.signal.aborted) return;
    if (graphicsLost || Module?.GL?.currentContext?.GLctx?.isContextLost()) lostGraphics();
    else report(error.message || String(error));
}
canvas.addEventListener("webglcontextlost", event => {
    event.preventDefault();
    if (!preparingSurface) lostGraphics();
});
canvas.addEventListener("webglcontextrestored", () => {
    if (!graphicsLost || document.visibilityState!=="visible") return;
    if (!coldLoss) reopenWarmRenderer();
    else if (coldRetryPending) reopen();
});
function firstVisibleFrame() {
    return new Promise(resolve=>{
        let frame=0;
        const finish=()=>{
            cancelAnimationFrame(frame);
            document.removeEventListener("visibilitychange",schedule);
            lifetime.signal.removeEventListener("abort",finish);
            resolve();
        };
        const schedule=()=>{
            cancelAnimationFrame(frame);
            if (document.visibilityState==="visible") {
                frame=requestAnimationFrame(()=>{if(document.visibilityState==="visible") finish()});
            }
        };
        document.addEventListener("visibilitychange",schedule);
        lifetime.signal.addEventListener("abort",finish,{once:true});
        if (lifetime.signal.aborted) finish(); else schedule();
    });
}
async function prepareSurface() {
    preparingSurface=true;
    try {
        // SDL requests an RGBA window with depth and stencil and no multisampling.
        // Reopening WebGL 2 on this canvas gives SDL this very same context.
        const gl=canvas.getContext("webgl2",{alpha:true,depth:true,stencil:true,antialias:false});
        if (!gl) throw new Error(word("web.graphics_unavailable"));
        const healthy=()=>!gl.isContextLost() && gl.drawingBufferWidth>0 && gl.drawingBufferHeight>0;
        await firstVisibleFrame();
        if (lifetime.signal.aborted) return false;
        if (!healthy()) {
            byId("load-label").textContent=word("web.reopening");
            const deadline=performance.now()+3000;
            do {await firstVisibleFrame()} while (!lifetime.signal.aborted && !healthy() && performance.now()<deadline);
            if (lifetime.signal.aborted) return false;
            if (!healthy()) {lostGraphics();return false}
            byId("load-label").textContent=word("web.loading");
        }
        return true;
    } finally {preparingSurface=false}
}
function flatSize() {
    const aspect=surfaceWidth/Math.max(1,surfaceHeight);
    const height=Math.min(420,Math.max(270,Math.round(surfaceHeight*.55)),Math.sqrt(260000/aspect));
    const density=window.devicePixelRatio || 1;
    return [Math.max(1,Math.round(height*aspect/density)),Math.max(1,Math.round(height/density))];
}
let resizeTask=0, surfaceWidth=0, surfaceHeight=0;
function sizeSurface() {
    const view=window.visualViewport, root=document.documentElement;
    const unzoomed=view && Math.abs(view.scale-1)<.01;
    const width=unzoomed ? Math.round(view.width) : root.clientWidth;
    const height=unzoomed ? Math.round(view.height) : root.clientHeight;
    if (!width || !height || (surfaceWidth===width && surfaceHeight===height)) return;
    surfaceWidth=width;surfaceHeight=height;
    const style=document.documentElement.style;
    style.setProperty("--surface-width",surfaceWidth+"px");
    style.setProperty("--surface-height",surfaceHeight+"px");
}
function fitFlatView() {
    sizeSurface();
    if(resizeTask || !ready || window.ZaubererXR.immersive?.())return;
    // A mobile rotation can suspend painting until SDL receives the new backing size.
    resizeTask=setTimeout(()=>{
        resizeTask=0;
        if(window.ZaubererXR.immersive?.())return;
        sizeSurface();
        const [width,height]=flatSize();
        const density=window.devicePixelRatio || 1;
        if(canvas.width!==Math.round(width*density) || canvas.height!==Math.round(height*density)){
            Module._za_flat_size(width,height);
        }
    },0);
}
sizeSurface();
window.addEventListener("resize",fitFlatView);
window.visualViewport?.addEventListener("resize",fitFlatView);
// SDL may apply the CSS viewport to the backing store after a rotation callback.
new MutationObserver(fitFlatView).observe(canvas,{attributes:true,attributeFilter:["width","height"]});

async function boot() {
    try {
        const startupData=new Map();
        async function readText(path) {
            const bytes=new Uint8Array(await (await fetchOK(path)).arrayBuffer());
            startupData.set(path,bytes);
            return new TextDecoder().decode(bytes);
        }
        const catalogs=await readText("game/locales/catalogs.list");
        const first=catalogs.split(/\r?\n/).map(line=>line.trim()).find(line=>line && !line.startsWith("#"));
        language=JSON.parse(await readText("game/"+first));
        document.querySelectorAll("[data-key]").forEach(el=>el.textContent=word(el.dataset.key));
        byId("load-label").textContent=word("web.loading");
        if(!navigator.locks) throw new Error(word("web.storage"));
        await navigator.locks.request("zauberer.profile",{ifAvailable:true},async lock=>{
            if(!lock){report(word("web.locked"));return}
            await loadFiles(startupData);
            startupData.clear();
            if (lifetime.signal.aborted) return;
            checkpointProfile=await mountProfile();
            await firstVisibleFrame();
            if (lifetime.signal.aborted || graphicsLost) return;
            sizeSurface();
            const [w,h]=flatSize();
            const density=window.devicePixelRatio || 1;
            canvas.width=Math.round(w*density);canvas.height=Math.round(h*density);
            // SDL measures CSS dimensions while creating its window, then multiplies by pixel density.
            canvas.style.width=w+"px";canvas.style.height=h+"px";
            try {
                // Present the sized canvas before SDL asks the browser for its drawing buffer.
                await firstVisibleFrame();
                if (lifetime.signal.aborted || graphicsLost) return;
                if (!await prepareSurface()) return;
                Module.callMain(["--repo-root","/","--game","/game","--profile","/profile","--width",String(w),"--height",String(h)]);
            } finally {
                canvas.style.removeProperty("width");canvas.style.removeProperty("height");
            }
            if (graphicsLost || lifetime.signal.aborted) return;
            const renderer=Module.GL?.currentContext?.GLctx;
            if (!renderer) {
                Module.pauseMainLoop?.();
                throw new Error(word("web.graphics_unavailable"));
            }
            if (renderer.isContextLost() || !renderer.drawingBufferWidth || !renderer.drawingBufferHeight) {
                lostGraphics();
                return;
            }
            ready=true;fitFlatView();refresh();
            if(!current)throw new Error(word("web.start_failed"));
            // A second failure before the mage acts or the view stays stable leaves Retry available.
            setTimeout(()=>{if(ready && !graphicsLost && !lifetime.signal.aborted) resetGraphicsRetry()},10000);
            byId("loading").hidden=true;canvas.focus();
            setInterval(refresh,110);
            const isLive=()=>ready && !failure;
            let frameCapture;
            if (new URLSearchParams(location.search).get("frames")==="1") {
                const {installFrameCapture}=await import("./frame-samples.js");
                if (!isLive()) return;
                frameCapture=installFrameCapture({controls:byId("frame-tools"),canvas,gl:renderer,
                    isLive,readView:()=>current,word,signal:lifetime.signal});
            }
            window.ZaubererXR.init({module:Module,canvas,button:byId("vr"),getState:()=>current,
                isLive,command,word,fitFlatView,frameCapture});
            await departure;
        });
    } catch(error){if(!lifetime.signal.aborted){console.error(error);bootError(error)}}
}
var Module={canvas,noInitialRun:true,
    print:message=>console.log("[Zauberer]",message),
    printErr:message=>console.warn("[Zauberer]",message),
    onRuntimeInitialized:boot,
    onAbort:bootError};
