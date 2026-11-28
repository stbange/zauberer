/* Run the release WASM host with ordinary game controls and its external files. */
"use strict";
const fs = require("node:fs");
const path = require("node:path");
const {parseArgs} = require("node:util");
const args = parseArgs({options:{
    dist:{type:"string"}, seed:{type:"string",default:"42"}, script:{type:"string"},
    "export-save":{type:"string"}, "import-save":{type:"string"}, frames:{type:"string",default:"39000"}
}}).values;
if(!args.dist || !args.script) throw Error("Supply --dist and --script.");
const root=path.resolve(args.dist);
const source=path.join(root,"zauberer.js");
const trace=[];
const log=line=>{trace.push(String(line));if(trace.length>100)trace.shift()};
const mod={
    noInitialRun:true, locateFile:name=>path.join(root,name), print:log, printErr:log,
    onRuntimeInitialized(){
        const vfs=mod.FS;
        for(const file of JSON.parse(fs.readFileSync(path.join(root,"manifest.json"))).files){
            vfs.mkdirTree(path.posix.dirname("/"+file));
            vfs.writeFile("/"+file,fs.readFileSync(path.join(root,file)));
        }
        vfs.writeFile("/game/qualification.lua",fs.readFileSync(args.script));
        vfs.mkdirTree("/profile/saves");
        if(args["import-save"]){
            const folder=path.resolve(args["import-save"]);
            for(const name of fs.readdirSync(folder).filter(f=>f.endsWith(".engb")))
                vfs.writeFile("/profile/saves/"+name,fs.readFileSync(path.join(folder,name)));
        }
        const result=mod.callMain(["--repo-root","/","--game","/game","--profile","/profile","--headless",
            "--seed",args.seed,"--test","qualification.lua","--frames",args.frames]);
        if(args["export-save"]){
            const output=path.resolve(args["export-save"]);
            fs.mkdirSync(output,{recursive:true});
            for(const file of vfs.readdir("/profile/saves").filter(f=>f.endsWith(".engb")))
                fs.writeFileSync(path.join(output,file),vfs.readFile("/profile/saves/"+file));
        }
        if(result || !trace.some(line=>line.includes("[PLAYTEST PASS]")))
            throw Error("WASM game test failed\n"+trace.join("\n"));
        process.stdout.write("WASM game journey passed for seed "+args.seed+"\n");
    }
};
// Emscripten's non-modular browser loader also supports the Node environment.
const boot=new Function("Module","require","__filename","__dirname","module",fs.readFileSync(source,"utf8"));
boot(mod,require,source,root,module);
