/* MIT. Feed native stereo views into the same engine runtime used on the flat screen. */
window.ZaubererXR = {
    async init({module:m,canvas,button,getState,command,held,word}) {
        if(!navigator.xr || !(await navigator.xr.isSessionSupported("immersive-vr").catch(()=>false))) return;
        button.hidden=false;
        let session=null,starting=false;
        button.onclick=async()=>{
            if(starting)return;
            if(session){await session.end().catch(()=>{});return}
            const gl=canvas.getContext("webgl2");
            if(!gl)return;
            starting=true;
            let next=null,fbo=null,ui=null,cleaned=false;
            const pointers=[],events=new AbortController();
            function cleanup(){
                if(cleaned)return;
                cleaned=true;events.abort();
                if(session===next)session=null;
                if(fbo!==null){m._eng_web_end_xr();m.GL.framebuffers[fbo]=null}
                pointers.forEach(p=>m._free(p));ui?.destroy();
                ["up","down","left","right"].forEach(x=>held(x,false));
                button.textContent=word("web.xr");canvas.focus();
            }
            try {
                next=await navigator.xr.requestSession("immersive-vr",{optionalFeatures:["local-floor","dom-overlay"],domOverlay:{root:document.getElementById("overlay")}});
                session=next;
                next.addEventListener("end",cleanup,{once:true});
                await gl.makeXRCompatible();
                if(cleaned)return;
                const layer=new XRWebGLLayer(session,gl);
                session.updateRenderState({baseLayer:layer});
                let floor=true;
                const space=await session.requestReferenceSpace("local-floor").catch(()=>{floor=false;return session.requestReferenceSpace("local")});
                if(cleaned)return;
                fbo=m.GL.getNewId(m.GL.framebuffers);
                m.GL.framebuffers[fbo]=layer.framebuffer;
                for(const count of [7,64,8,24])pointers.push(m._malloc(count*4));
                const [head,eyes,ports,hands]=pointers;
                ui=session.domOverlayState ? null : makePanel(gl);
                button.textContent=word("web.leave");
                let last=0,arm=true;
                document.getElementById("overlay").addEventListener("beforexrselect",e=>{
                    if(e.target.closest?.("button,dialog"))e.preventDefault();
                },{signal:events.signal});
                const onSelect=e=>{
                    if(next.domOverlayState && getState()?.panel)return;
                    if(ui && getState()?.panel) {if(ui.hit!==null)command(ui.hit)}
                    else command(-1);
                };
                next.addEventListener("select",onSelect);
                function frame(now,xrFrame){
                    if(!session)return;
                    session.requestAnimationFrame(frame);
                    const pose=xrFrame.getViewerPose(space);
                    if(!pose || pose.views.length<2)return;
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
                    let ray=null,movingHand=false;
                    for(const input of session.inputSources){
                        const i=input.handedness==="left"?0:1;
                        const pp=xrFrame.getPose(input.gripSpace||input.targetRaySpace,space),gp=input.gamepad;
                        if(!pp)continue;
                        const p=pp.transform.position,o=pp.transform.orientation;
                        const ax=gp?.axes||[],x=ax[2]??ax[0]??0,y=ax[3]??ax[1]??0;
                        raw.set([p.x,p.y+(floor?0:1.62),p.z,o.x,o.y,o.z,o.w,gp?.buttons[0]?.value||0,gp?.buttons[1]?.value||0,x,y,1],i*12);
                        if(i===1)ray=xrFrame.getPose(input.targetRaySpace,space)?.transform;
                        if(i===0 && !getState()?.panel){
                            movingHand=true;
                            held("left",x<-.35);held("right",x>.35);held("up",y<-.35);held("down",y>.35);
                        }else if(i===1){
                            if(Math.abs(x)>.7 && arm){m._za_look(Math.sign(x)*30,0);arm=false}
                            if(Math.abs(x)<.3)arm=true;
                        }
                    }
                    if(!movingHand)["left","right","up","down"].forEach(direction=>held(direction,false));
                    m.HEAPF32.set(raw,hands>>2);
                    if(ray) m._za_ray(ray.matrix[12],ray.matrix[14],-ray.matrix[8],-ray.matrix[10]);
                    m._za_xr_size(layer.framebufferWidth,layer.framebufferHeight);
                    m._za_xr_step(last?Math.min(.05,(now-last)/1000):1/90);
                    last=now;
                    m._eng_web_submit_xr_frame(fbo,head,eyes,ports,hands);
                    if(ui)ui.draw(getState(),pose,views,ray,layer.framebuffer);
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
function makePanel(gl) {
    const surface=document.createElement("canvas");surface.width=768;surface.height=960;
    const ctx=surface.getContext("2d");
    const program=gl.createProgram();
    const sources=[
        [gl.VERTEX_SHADER,"#version 300 es\nuniform mat4 mvp;out vec2 uv;void main(){vec2 p=vec2((gl_VertexID==1||gl_VertexID==3)?1.:-1.,gl_VertexID>=2?1.:-1.);uv=vec2(p.x*.5+.5,.5-p.y*.5);gl_Position=mvp*vec4(p.x*.34,p.y*.425,-.87,1.);}"],
        [gl.FRAGMENT_SHADER,"#version 300 es\nprecision mediump float;in vec2 uv;uniform sampler2D tex;out vec4 color;void main(){color=texture(tex,uv);}"]];
    const shaders=sources.map(([type,source])=>{const s=gl.createShader(type);gl.shaderSource(s,source);gl.compileShader(s);gl.attachShader(program,s);return s});
    gl.linkProgram(program);
    const matrix=gl.getUniformLocation(program,"mvp"),tex=gl.createTexture(),vao=gl.createVertexArray();
    let sig="",rows=[],cursor=null;
    function mul(a,b){
        const d=new Float32Array(16);
        for(let c=0;c<4;c++)for(let r=0;r<4;r++)for(let k=0;k<4;k++)d[4*c+r]+=a[4*k+r]*b[4*c+k];
        return d;
    }
    function paint(s){
        ctx.fillStyle="#18252a";ctx.fillRect(0,0,768,960);ctx.fillStyle="#dfc18b";ctx.fillRect(16,14,736,3);
        ctx.font="26px sans-serif";ctx.fillText(s.place,30,60);
        ctx.fillStyle="#fff1d4";ctx.font="43px serif";ctx.fillText(s.title,30,124,705);
        ctx.font="23px sans-serif";let y=164,line="";
        if(s.map){drawSurvey(ctx,s.map,30,147,705,280);y=463}
        for(const segment of s.body.split(/\s+/)){
            if(ctx.measureText(line+segment).width>694){ctx.fillText(line,30,y);y+=27;line=""}
            line+=segment+" ";
        }
        if(line){ctx.fillText(line,30,y);y+=38}
        rows=[];const options=[...s.options,"‹"];
        const h=Math.min(62,Math.max(36,(925-y)/options.length));
        options.forEach((label,i)=>{
            rows.push({y,h,index:i===s.options.length?-2:i+1});
            ctx.fillStyle=cursor===i?"#5a6250":"#29393e";ctx.fillRect(26,y,716,h-4);
            ctx.fillStyle="#fff0d7";ctx.fillText(label,45,y+h*.62,680);y+=h;
        });
    }
    const api={hit:null,draw(s,pose,views,ray,fbo){
        if(!s?.panel){api.hit=null;return}
        let pointed=null;
        if(ray){
            const r=mul(pose.transform.inverse.matrix,ray.matrix);
            const z=(-.87-r[14])/(-r[10]);
            const x=(r[12]-r[8]*z)/.68+.5,y=.5-(r[13]-r[9]*z)/.85;
            if(z>0 && x>=0 && x<=1){
                const idx=rows.findIndex(row=>y*960>=row.y && y*960<=row.y+row.h);if(idx>=0)pointed=idx;
            }
        }
        const state=JSON.stringify([s,pointed]);
        const previousProgram=gl.getParameter(gl.CURRENT_PROGRAM),previousVAO=gl.getParameter(gl.VERTEX_ARRAY_BINDING);
        const active=gl.getParameter(gl.ACTIVE_TEXTURE);gl.activeTexture(gl.TEXTURE0);
        const previousTexture=gl.getParameter(gl.TEXTURE_BINDING_2D), previousFbo=gl.getParameter(gl.FRAMEBUFFER_BINDING);
        const depth=gl.isEnabled(gl.DEPTH_TEST),cull=gl.isEnabled(gl.CULL_FACE),blend=gl.isEnabled(gl.BLEND);
        gl.bindFramebuffer(gl.FRAMEBUFFER,fbo);gl.disable(gl.DEPTH_TEST);gl.disable(gl.CULL_FACE);gl.disable(gl.BLEND);
        gl.useProgram(program);gl.bindVertexArray(vao);gl.bindTexture(gl.TEXTURE_2D,tex);
        if(sig!==state){
            cursor=pointed;paint(s);sig=state;
            gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,surface);
            gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
        }
        api.hit=pointed===null?null:rows[pointed]?.index??null;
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
