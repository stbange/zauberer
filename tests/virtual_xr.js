/* MIT. Simulates a stereo XR device boundary for an otherwise real WebGL/WASM game. */
(() => {
    "use strict";
    const profile = window.__xrProfile;
    const height = profile.height ?? 1.62;
    const ipd = 0.064;
    const size = 288;
    let session, layer, headX = 0, headYaw = 0, headPitch = 0, aimY = 0, pointingForward = true;
    let rightAim = null;
    let leftGrip = {x:-.12,y:1.76,z:-.30};
    let frameCount = 0;
    const requests = [];
    const labels = new Map();
    let panelBackground = null;
    const originalFillRect = CanvasRenderingContext2D.prototype.fillRect;
    CanvasRenderingContext2D.prototype.fillRect = function(x,y,w,h) {
        if (this.canvas.width===768 && this.canvas.height===960 && x===0 && y===0 && w===768 && h===960) labels.clear();
        return originalFillRect.call(this,x,y,w,h);
    };
    const originalFillText = CanvasRenderingContext2D.prototype.fillText;
    CanvasRenderingContext2D.prototype.fillText = function(label, x, y, ...more) {
        if (this.canvas.width === 768 && this.canvas.height === 960) {
            labels.set(label, y);
            if (!panelBackground) panelBackground = this.getImageData(1,1,1,1).data;
        }
        return originalFillText.call(this, label, x, y, ...more);
    };

    const transform = (x, y, z, forward = true) => {
        const yaw=headYaw+(forward?0:Math.PI);
        const cy=Math.cos(yaw/2),sy=Math.sin(yaw/2),cx=Math.cos(headPitch/2),sx=Math.sin(headPitch/2);
        const pose=new DOMMatrix().translateSelf(x,y,z)
            .rotateAxisAngleSelf(0,1,0,yaw*180/Math.PI).rotateAxisAngleSelf(1,0,0,headPitch*180/Math.PI);
        return {position:{x,y,z,w:1},orientation:{x:cy*sx,y:sy*cx,z:-sy*sx,w:cy*cx},
            matrix:pose.toFloat32Array(),inverse:{matrix:pose.inverse().toFloat32Array()}};
    };
    const projection = () => {
        const near = .05, far = 200, f = 1.25;
        return Float32Array.from([f,0,0,0,0,f,0,0,0,0,(far+near)/(near-far),-1,0,0,2*far*near/(near-far),0]);
    };
    const right = {handedness:"right",targetRayMode:"tracked-pointer",
        targetRaySpace:{side:"right"},gripSpace:{side:"right"},
        gamepad:{axes:[0,0,0,0],buttons:[{value:0},{value:0}]}};
    const left = {handedness:"left",targetRayMode:"tracked-pointer",
        targetRaySpace:{side:"left"},gripSpace:{side:"left"},
        gamepad:{axes:[0,0,0,0],buttons:[{value:0},{value:0}]}};
    const frame = () => {
        const headY = profile.floor ? height : 0;
        const viewer = {transform:transform(headX,headY,0), views:["left","right"].map((eye,i)=>{
            const offset=(i?1:-1)*ipd/2;
            return {eye,transform:transform(headX+Math.cos(headYaw)*offset,headY,-Math.sin(headYaw)*offset),
                projectionMatrix:projection()};
        })};
        return {
            session,
            getViewerPose: () => viewer,
            getPose: source => ({transform:source === right.targetRaySpace && rightAim ? rightAim : source.side === "right" ?
                transform(headX+aimY*Math.sin(headYaw)*Math.sin(headPitch),headY+aimY*Math.cos(headPitch),
                    aimY*Math.cos(headYaw)*Math.sin(headPitch),pointingForward) :
                transform(leftGrip.x,profile.floor?leftGrip.y:leftGrip.y-height,leftGrip.z)})
        };
    };
    class VirtualSession extends EventTarget {
        constructor() {
            super();
            this.inputSources = [right,left]; // Deliberately opposite the handedness-index order.
            this.domOverlayState = profile.overlay ? {type:"screen"} : null;
            this.ended = false;
            this.callbacks = new Map();
            this.nextHandle = 0;
            this.spaces = [];
            this.renderState = {};
        }
        async requestReferenceSpace(type) {
            this.spaces.push(type);
            if (type === "local-floor" && !profile.floor)
                throw new DOMException("Virtual profile offers local only","NotSupportedError");
            return {type};
        }
        updateRenderState(state) {this.renderState = {...this.renderState,...state};}
        requestAnimationFrame(cb) {
            const id = ++this.nextHandle;
            this.callbacks.set(id,cb);
            return id;
        }
        cancelAnimationFrame(id) {this.callbacks.delete(id);}
        async end() {
            if (!this.ended) {
                this.ended = true;
                this.callbacks.clear();
                this.dispatchEvent(new Event("end"));
            }
        }
    }
    const xr = {
        isSessionSupported: async mode => mode === "immersive-vr",
        requestSession: async (mode,init) => {
            if (mode !== "immersive-vr") throw Error("Unexpected session mode");
            requests.push({mode,features:[...init.optionalFeatures],overlayRoot:init.domOverlay?.root?.id});
            session = new VirtualSession();
            return session;
        }
    };
    Object.defineProperty(navigator,"xr",{value:xr,configurable:true});
    Object.defineProperty(WebGL2RenderingContext.prototype,"makeXRCompatible",
        {value:async function() {},configurable:true});
    class VirtualLayer {
        constructor(s, gl) {
            if (s !== session || !(gl instanceof WebGL2RenderingContext)) throw Error("Invalid layer");
            this.gl = gl;
            this.framebufferWidth = size*2;
            this.framebufferHeight = size;
            // Use real RGBA and depth/stencil attachments for the native renderer.
            const oldFbo=gl.getParameter(gl.FRAMEBUFFER_BINDING),
                oldTexture=gl.getParameter(gl.TEXTURE_BINDING_2D),
                oldRender=gl.getParameter(gl.RENDERBUFFER_BINDING);
            this.framebuffer=gl.createFramebuffer();
            this.color=gl.createTexture(); this.depth=gl.createRenderbuffer();
            gl.bindFramebuffer(gl.FRAMEBUFFER,this.framebuffer);
            gl.bindTexture(gl.TEXTURE_2D,this.color);
            gl.texStorage2D(gl.TEXTURE_2D,1,gl.RGBA8,size*2,size);
            gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,this.color,0);
            gl.bindRenderbuffer(gl.RENDERBUFFER,this.depth);
            gl.renderbufferStorage(gl.RENDERBUFFER,gl.DEPTH24_STENCIL8,size*2,size);
            gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.DEPTH_STENCIL_ATTACHMENT,gl.RENDERBUFFER,this.depth);
            if (gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE) throw Error("XR framebuffer incomplete");
            gl.bindTexture(gl.TEXTURE_2D,oldTexture);gl.bindRenderbuffer(gl.RENDERBUFFER,oldRender);
            gl.bindFramebuffer(gl.FRAMEBUFFER,oldFbo);
            layer=this;
        }
        getViewport(view) {return {x:view.eye==="left"?0:size,y:0,width:size,height:size};}
    }
    Object.defineProperty(window,"XRWebGLLayer",{value:VirtualLayer,configurable:true});
    function readEyes() {
        const gl=layer.gl, old=gl.getParameter(gl.READ_FRAMEBUFFER_BINDING);
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER,layer.framebuffer);
        const data=new Uint8Array(size*2*size*4);
        gl.readPixels(0,0,size*2,size,gl.RGBA,gl.UNSIGNED_BYTE,data);
        gl.bindFramebuffer(gl.READ_FRAMEBUFFER,old);
        return data;
    }
    function pixels() {
        const data=readEyes();
        let lo=[255,255],hi=[0,0], sum=[0,0],different=0;
        const panelPixels=[0,0];
        const hashes=[2166136261,2166136261];
        for(let y=0;y<size;y++)for(let x=0;x<size;x++){
            const leftOffset=(y*size*2+x)*4,rightOffset=leftOffset+size*4;
            let diff=0;
            for(let eye=0;eye<2;eye++) {
                const offset=eye?rightOffset:leftOffset;
                const luma=(data[offset]+data[offset+1]+data[offset+2])/3;
                lo[eye]=Math.min(lo[eye],luma);hi[eye]=Math.max(hi[eye],luma);sum[eye]+=luma;
                if(panelBackground && Math.abs(data[offset]-panelBackground[0])+
                        Math.abs(data[offset+1]-panelBackground[1])+Math.abs(data[offset+2]-panelBackground[2])<=3)
                    panelPixels[eye]++;
                for(let c=0;c<3;c++)hashes[eye]=Math.imul(hashes[eye]^data[offset+c],16777619)>>>0;
            }
            for(let c=0;c<3;c++)diff+=Math.abs(data[leftOffset+c]-data[rightOffset+c]);
            if(diff>15)different++;
        }
        return {range:hi.map((v,i)=>+(v-lo[i]).toFixed(1)),mean:sum.map(v=>+(v/(size*size)).toFixed(2)),
            hashes,differentPixels:different,area:size*size,panelBackgroundPixels:panelPixels};
    }
    window.virtualXR = {
        get ready(){return !!session && session.callbacks.size>0;},
        get ended(){return session?.ended === true;},
        get info(){return {requests,spaces:session.spaces,frames:frameCount,
            pending:session.callbacks.size,webgl:layer.gl.getParameter(layer.gl.VERSION)};},
        tick(count=1) {
            for(let n=0;n<count;n++) {
                if(!session||session.ended||session.callbacks.size!==1)throw Error("XR frame scheduling broke");
                const callbacks=Array.from(session.callbacks.values());
                session.callbacks.clear();
                const current=frame();
                frameCount++;
                for(const cb of callbacks)cb(frameCount*1000/90,current);
            }
            return frameCount;
        },
        moveHead(x){headX=x;},
        turnHead(degrees){headYaw=degrees*Math.PI/180;},
        nodHead(degrees){headPitch=degrees*Math.PI/180;},
        moveLeftGrip(x,y,z){leftGrip={x,y,z};},
        pointFrom(x,y,z,yaw,pitch){
            const m=new DOMMatrix().translateSelf(x,profile.floor?y:y-1.62,z)
                .rotateAxisAngleSelf(0,1,0,yaw).rotateAxisAngleSelf(1,0,0,pitch);
            rightAim={matrix:m.toFloat32Array()};
        },
        rightStick(x,y){right.gamepad.axes=[0,0,x,y];},
        leftStick(x,y){left.gamepad.axes=[0,0,x,y];},
        rightTracked(tracked){
            const others=Array.from(session.inputSources).filter(source=>source!==right);
            session.inputSources=tracked?[right,...others]:others;
        },
        rightOnly(enabled){session.inputSources=enabled?[right]:[right,left];},
        squeeze(side){const e=new Event("squeeze");Object.assign(e,{inputSource:side==="left"?left:right,frame:frame()});session.dispatchEvent(e);},
        point(forward){pointingForward=forward;},
        showsLabel(label) { return labels.has(label); },
        pointToLabel(label) {
            if(!labels.has(label))throw Error("XR panel has not drawn "+label);
            aimY=(.5-(labels.get(label)-8)/960)*.85;
            pointingForward=true;
        },
        select() {
            const e=new Event("select");Object.assign(e,{inputSource:right,frame:frame()});session.dispatchEvent(e);
        },
        overlayClick(button) {
            const event=new Event("beforexrselect",{bubbles:true,cancelable:true});
            const allowed=button.dispatchEvent(event);
            if(allowed) this.select();
            button.click();
            return !allowed;
        },
        pixels,readEyes,
        end(){return session.end();}
    };
})();
