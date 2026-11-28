/* MIT. Record the last WebGL allocations at a failed WebKit opening, without fetching extensions. */
(() => {
    if (window.top !== window || !window.WebGL2RenderingContext) return;
    const counts={}, tail=[], restore=[];
    let raster=null,opening=null,allocatedBuffers=0,openedAt=0;
    const canvas=HTMLCanvasElement.prototype,context=canvas.getContext;
    const recordContext=function(kind,...args){
        const gl=context.call(this,kind,...args);
        if(this.id==="canvas" && kind==="webgl2" && gl && !raster){
            raster=[gl.drawingBufferWidth,gl.drawingBufferHeight];openedAt=performance.now();
            opening={visibility:document.visibilityState,focused:document.hasFocus(),canvas:[this.width,this.height],
                viewport:[innerWidth,innerHeight],lost:gl.isContextLost()};
        }
        return gl;
    };
    canvas.getContext=recordContext;
    restore.push(()=>{if(canvas.getContext===recordContext)canvas.getContext=context});
    const proto=WebGL2RenderingContext.prototype;
    for(const name of ["getExtension","compileShader","linkProgram","texImage2D","bufferData","checkFramebufferStatus","drawElements"]){
        const original=proto[name];
        if(typeof original!=="function")continue;
        const wrapper=function(...args){
            if(this.canvas?.id==="canvas"){
                counts[name]=(counts[name]||0)+1;
                let item=name;
                if(name==="getExtension")item+=" "+args[0];
                if(name==="texImage2D" && args.length>=9)item+=" "+args[3]+"x"+args[4];
                if(name==="bufferData"){
                    const source=args[1],unit=source?.BYTES_PER_ELEMENT||1;
                    if(typeof source==="number")allocatedBuffers+=source;
                    else if(source)allocatedBuffers+=args[4]?args[4]*unit:source.byteLength-(args[3]||0)*unit;
                }
                if(item!==tail.at(-1)){tail.push(item);if(tail.length>10)tail.shift()}
            }
            return original.apply(this,args);
        };
        proto[name]=wrapper;
        restore.push(()=>{if(proto[name]===wrapper)proto[name]=original});
    }
    document.addEventListener("webglcontextlost",event=>{
        const opening=document.getElementById("loading");
        if(event.target.id!=="canvas" || !opening || opening.hidden)return;
        const key="test.opening.losses",rows=JSON.parse(sessionStorage.getItem(key)||"[]");
        rows.push({reason:event.statusMessage||"",raster,opening,counts,tail,bufferBytes:allocatedBuffers,
            msSinceContext:openedAt?Math.round(performance.now()-openedAt):null});
        sessionStorage.setItem(key,JSON.stringify(rows.slice(-3)));
    },true);
    addEventListener("DOMContentLoaded",()=>{
        const loading=document.getElementById("loading");
        if(!loading)return;
        const watch=new MutationObserver(()=>{
            if(!loading.hidden)return;
            restore.forEach(fn=>fn());watch.disconnect();
        });
        watch.observe(loading,{attributes:true,attributeFilter:["hidden"]});
    },{once:true});
})();
