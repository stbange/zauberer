/* MIT. Feed native stereo views into the same engine runtime used on the flat screen. */
window.ZaubererXR = {
    async init({module:m,canvas,button,getState,isLive,command,held,word,fitFlatView,frameCapture}) {
        if(!navigator.xr || !(await navigator.xr.isSessionSupported("immersive-vr").catch(()=>false))) return;
        if (!isLive()) return;
        button.hidden=false;
        let session=null,starting=false;
        this.immersive=()=>session!==null;
        this.suspend=()=>session?.end().catch(()=>{});
        button.onclick=async()=>{
            if(starting || !isLive())return;
            if(session){await session.end().catch(()=>{});return}
            const gl=canvas.getContext("webgl2");
            if(!gl)return;
            starting=true;
            let next=null,fbo=null,ui=null,cleaned=false,recordFrame=null;
            const pointers=[],events=new AbortController();
            let blinkActive=false,blinkReady=false;
            function cancelBlink(){
                if(blinkActive)m._za_blink(0,0,0,0,0,0,0);
                blinkActive=false;blinkReady=false;
            }
            function cleanup(){
                if(cleaned)return;
                cleaned=true;events.abort();cancelBlink();
                if(session===next)session=null;
                if(fbo!==null){m._eng_web_end_xr();m.GL.framebuffers[fbo]=null}
                pointers.forEach(p=>m._free(p));ui?.destroy();
                ["up","down","left","right"].forEach(x=>held(x,false));
                button.textContent=word("web.xr");canvas.focus();fitFlatView();
            }
            try {
                next=await navigator.xr.requestSession("immersive-vr",{optionalFeatures:["local-floor","dom-overlay"],domOverlay:{root:document.getElementById("overlay")}});
                if(!isLive()){await next.end();return}
                session=next;
                next.addEventListener("end",cleanup,{once:true});
                next.addEventListener("visibilitychange",()=>{
                    if(next.visibilityState!=="visible"){cancelBlink();recordFrame?.(null)}
                },{signal:events.signal});
                await gl.makeXRCompatible();
                if(cleaned)return;
                const layer=new XRWebGLLayer(session,gl);
                session.updateRenderState({baseLayer:layer});
                let floor=true;
                const space=await session.requestReferenceSpace("local-floor").catch(()=>{floor=false;return session.requestReferenceSpace("local")});
                if(cleaned)return;
                recordFrame=frameCapture?.immersive(next,layer,floor);
                fbo=m.GL.getNewId(m.GL.framebuffers);
                m.GL.framebuffers[fbo]=layer.framebuffer;
                for(const count of [7,64,8,24])pointers.push(m._malloc(count*4));
                const [head,eyes,ports,hands]=pointers;
                ui=session.domOverlayState ? null : makePanel(gl,word);
                button.textContent=word("web.leave");
                let last=0,arm=true;
                document.getElementById("overlay").addEventListener("beforexrselect",e=>{
                    if(e.target.closest?.("button,dialog"))e.preventDefault();
                },{signal:events.signal});
                const onSelect=e=>{
                    if(blinkActive){cancelBlink();return}
                    if(next.domOverlayState && getState()?.panel)return;
                    if(ui && getState()?.panel) ui.select(command);
                    else command(-1);
                };
                next.addEventListener("select",onSelect);
                next.addEventListener("squeeze",event=>{
                    const state=getState();
                    if(!state?.alive || state.mode!=="walk")return;
                    const side=event.inputSource?.handedness;
                    if(side==="left" || (side==="right" && !Array.from(next.inputSources).some(input=>input.handedness==="left")))command(-3);
                });
                function frame(now,xrFrame){
                    if(session!==next || !isLive())return;
                    session.requestAnimationFrame(frame);
                    const pose=xrFrame.getViewerPose(space);
                    if(!pose || pose.views.length<2 || (next.visibilityState && next.visibilityState!=="visible")){
                        cancelBlink();recordFrame?.(null);return;
                    }
                    const pos=pose.transform.position,rot=pose.transform.orientation;
                    m.HEAPF32.set([pos.x,pos.y+(floor?0:1.62),pos.z,rot.x,rot.y,rot.z,rot.w],head>>2);
                    const views=[];
                    pose.views.slice(0,2).forEach((v,i)=>{
                        const viewport=layer.getViewport(v);
                        const view=new Float32Array(v.transform.inverse.matrix);
                        if(!floor){view[12]-=view[4]*1.62;view[13]-=view[5]*1.62;view[14]-=view[6]*1.62}
                        m.HEAPF32.set(view,(eyes>>2)+i*32);
                        m.HEAPF32.set(v.projectionMatrix,(eyes>>2)+i*32+16);
                        m.HEAP32.set([viewport.x,viewport.y,viewport.width,viewport.height],(ports>>2)+i*4);
                        views.push({v,viewport});
                    });
                    const raw=new Float32Array(24);
                    let ray=null,walkX=0,walkY=0,turnX=0,aimY=0;
                    for(const input of session.inputSources){
                        const i=input.handedness==="left"?0:1;
                        const pp=xrFrame.getPose(input.gripSpace||input.targetRaySpace,space),gp=input.gamepad;
                        if(!pp)continue;
                        const p=pp.transform.position,o=pp.transform.orientation;
                        const ax=gp?.axes||[],x=ax[2]??ax[0]??0,y=ax[3]??ax[1]??0;
                        raw.set([p.x,p.y+(floor?0:1.62),p.z,o.x,o.y,o.z,o.w,gp?.buttons[0]?.value||0,gp?.buttons[1]?.value||0,x,y,1],i*12);
                        if(i===1){ray=xrFrame.getPose(input.targetRaySpace,space)?.transform;turnX=x;aimY=y}
                        else {walkX=x;walkY=y}
                    }
                    const state=getState();
                    const wasAiming=blinkActive;
                    if(!ray || !state?.alive || state.mode!=="walk")cancelBlink();
                    else {
                        if(Math.abs(turnX)<.3 && Math.abs(aimY)<.3 && !blinkActive)blinkReady=true;
                        if(blinkReady && aimY<-.72 && Math.abs(turnX)<.45){blinkActive=true;blinkReady=false}
                        if(blinkActive){
                            const r=ray.matrix;
                            if(Math.abs(turnX)>.6 || aimY>.45)cancelBlink();
                            else {
                                const release=aimY>-.30;
                                m._za_blink(release?2:1,r[12],r[13]+(floor?0:1.62),r[14],-r[8],-r[9],-r[10]);
                                if(release)blinkActive=false;
                            }
                        }
                    }
                    if(ray && state?.mode==="walk" && !wasAiming && !blinkActive && Math.abs(turnX)>.7 && arm){
                        m._za_look(Math.sign(turnX)*30,0);arm=false;
                    }
                    if(Math.abs(turnX)<.3)arm=true;
                    const walking=!state?.panel && !blinkActive && !wasAiming;
                    held("left",walking && walkX<-.35);held("right",walking && walkX>.35);
                    held("up",walking && walkY<-.35);held("down",walking && walkY>.35);
                    m.HEAPF32.set(raw,hands>>2);
                    if(ray) m._za_ray(ray.matrix[12],ray.matrix[14],-ray.matrix[8],-ray.matrix[10]);
                    m._za_xr_size(layer.framebufferWidth,layer.framebufferHeight);
                    m._za_xr_step(last?Math.min(.05,(now-last)/1000):1/90);
                    last=now;
                    m._eng_web_submit_xr_frame(fbo,head,eyes,ports,hands);
                    if(ui)ui.draw(getState(),pose,views,ray,layer.framebuffer);
                    if(recordFrame?.(now,views,pos.y+(floor?0:1.62)))recordFrame=null;
                }
                session.requestAnimationFrame(frame);
            } catch(error) {
                if(next)await next.end().catch(()=>{});
                cleanup();document.getElementById("notice").textContent=word("web.xr_failed");
            } finally {starting=false}
        };
    }
};

// A head-relative reading surface for headsets without WebXR DOM Overlay.
// Choices are ray-tested in the same local coordinates as the rendered page.
function makePanel(gl,word) {
    const surface=document.createElement("canvas");surface.width=768;surface.height=960;
    const ctx=surface.getContext("2d");
    const program=gl.createProgram();
    const sources=[
        [gl.VERTEX_SHADER,"#version 300 es\nuniform mat4 mvp;out vec2 uv;void main(){vec2 p=vec2((gl_VertexID==1||gl_VertexID==3)?1.:-1.,gl_VertexID>=2?1.:-1.);uv=vec2(p.x*.5+.5,.5-p.y*.5);gl_Position=mvp*vec4(p.x*.34,p.y*.425,-.87,1.);}"],
        [gl.FRAGMENT_SHADER,"#version 300 es\nprecision mediump float;in vec2 uv;uniform sampler2D tex;out vec4 color;void main(){color=texture(tex,uv);}"]];
    const shaders=sources.map(([type,source])=>{const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);gl.attachShader(program,s);return s});
    gl.linkProgram(program);
    const matrix=gl.getUniformLocation(program,"mvp"),tex=gl.createTexture(),vao=gl.createVertexArray();
    let pages=[],rows=[],page=0,lastScreen=null,drawnHover=null,dirty=true;
    function mul(a,b){
        const d=new Float32Array(16);
        for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let k=0;k<4;k++)d[4*c+r]+=a[4*k+r]*b[4*c+k];
        return d;
    }
    function paginate(s) {
        const blocks=[];
        if(s.map)blocks.push({map:s.map,h:284});
        ctx.font="23px sans-serif";
        if(s.body)for(const paragraph of s.body.split("\n")){
            let line="";
            for(const word of paragraph.split(/\s+/).filter(Boolean)){
                const proposed=line ? line+" "+word : word;
                if(line && ctx.measureText(proposed).width>690){
                    blocks.push({text:line,h:29});line=word;
                }else line=proposed;
            }
            blocks.push({text:line,h:line?29:15});
        }
        s.options.forEach((label,i)=>blocks.push({label,value:i+1,h:56}));
        const result=[[]];let height=0;
        for(const block of blocks){
            if(height+block.h>632){result.push([]);height=0}
            result[result.length-1].push(block);height+=block.h;
        }
        return result;
    }
    function layout(s){
        rows=[];let y=147;
        for(const block of pages[page]){rows.push({...block,y});y+=block.h}
        if(pages.length>1){
            if(page>0)rows.push({label:word("web.prev"),value:"prev",y:793,h:44});
            if(page+1<pages.length)rows.push({label:word("web.next"),value:"next",y:841,h:44});
        }
        if(s.mode!=="working" && s.mode!=="death" && s.mode!=="terrain")
            rows.push({label:word("web.back"),value:-2,y:896,h:48});
    }
    function paint(s,hover){
        ctx.fillStyle="#222529";ctx.fillRect(0,0,768,960);ctx.fillStyle="#cdd3d5";ctx.fillRect(16,14,736,3);
        ctx.font="26px sans-serif";ctx.fillText(s.place,30,60,520);
        if(pages.length>1){
            ctx.font="20px sans-serif";ctx.textAlign="right";
            ctx.fillText(word("web.page").replace("%d",page+1).replace("%d",pages.length),737,58,210);
            ctx.textAlign="left";
        }
        ctx.fillStyle="#edefef";ctx.font="43px serif";ctx.fillText(s.title,30,124,705);
        ctx.font="23px sans-serif";
        rows.forEach((row,i)=>{
            if(row.map){drawSurvey(ctx,row.map,30,row.y,705,row.h-8);return}
            if(row.value===undefined){ctx.fillStyle="#edefef";ctx.fillText(row.text,30,row.y+24,698);return}
            ctx.fillStyle=hover===i?"#3e4549":"#292e32";ctx.fillRect(26,row.y,716,row.h-4);
            ctx.strokeStyle=hover===i?"#edefef":"#757e83";ctx.lineWidth=hover===i?3:1;
            ctx.strokeRect(27,row.y+1,714,row.h-6);
            ctx.fillStyle="#edefef";ctx.fillText(row.label,45,row.y+row.h*.62,680);
        });
    }
    const api={hit:null,select(command){
        if(api.hit===null)return;
        if(api.hit==="next"||api.hit==="prev"){
            page+=api.hit==="next"?1:-1;layout(lastScreen);dirty=true;api.hit=null;
        }else command(api.hit);
    },draw(s,pose,views,ray,fbo){
        if(!s?.panel){api.hit=null;lastScreen=null;return}
        if(s!==lastScreen){
            if(s.mode!==lastScreen?.mode || s.title!==lastScreen?.title)page=0;
            pages=paginate(s);page=Math.min(page,pages.length-1);layout(s);lastScreen=s;dirty=true;
        }
        let pointed=null;
        if(ray){
            const r=mul(pose.transform.inverse.matrix,ray.matrix);
            const z=(-.87-r[14])/(-r[10]);
            const x=(r[12]-r[8]*z)/.68+.5,y=.5-(r[13]-r[9]*z)/.85;
            if(z>0 && x*768>=26 && x*768<=742){
                const index=rows.findIndex(row=>row.value!==undefined && y*960>=row.y && y*960<=row.y+row.h-4);
                if(index>=0)pointed=index;
            }
        }
        const previousProgram=gl.getParameter(gl.CURRENT_PROGRAM),previousVAO=gl.getParameter(gl.VERTEX_ARRAY_BINDING);
        const active=gl.getParameter(gl.ACTIVE_TEXTURE);gl.activeTexture(gl.TEXTURE0);
        const previousTexture=gl.getParameter(gl.TEXTURE_BINDING_2D), previousFbo=gl.getParameter(gl.FRAMEBUFFER_BINDING);
        const depth=gl.isEnabled(gl.DEPTH_TEST),cull=gl.isEnabled(gl.CULL_FACE),blend=gl.isEnabled(gl.BLEND);
        gl.bindFramebuffer(gl.FRAMEBUFFER,fbo);gl.disable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.disable(gl.BLEND);
        gl.useProgram(program);gl.bindVertexArray(vao);gl.bindTexture(gl.TEXTURE_2D,tex);
        if(dirty || drawnHover!==pointed){
            paint(s,pointed);dirty=false;drawnHover=pointed;
            gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,surface);
            gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
        }
        api.hit=pointed===null?null:rows[pointed]?.value??null;
        views.forEach(({v,viewport})=>{
            gl.viewport(viewport.x,viewport.y,viewport.width,viewport.height);
            gl.uniformMatrix4fv(matrix,false,mul(v.projectionMatrix,mul(v.transform.inverse.matrix,pose.transform.matrix)));
            gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
        });
        if(depth)gl.enable(gl.DEPTH_TEST);if(cull)gl.enable(gl.CULL_FACE);if(blend)gl.enable(gl.BLEND);
        gl.bindTexture(gl.TEXTURE_2D,previousTexture);gl.activeTexture(active);gl.bindVertexArray(previousVAO);
        gl.useProgram(previousProgram);gl.bindFramebuffer(gl.FRAMEBUFFER,previousFbo);
    },destroy(){gl.deleteTexture(tex);gl.deleteVertexArray(vao);gl.deleteProgram(program);shaders.forEach(shader=>gl.deleteShader(shader))}};
    return api;
}
