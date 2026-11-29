/* MIT. The paper survey and the headset page use the same normalized scene coordinates. */
function drawSurvey(ctx,map,left,top,width,height) {
    ctx.save();
    ctx.translate(left,top);
    ctx.fillStyle="#d8d9d3";
    ctx.fillRect(0,0,width,height);
    const pad=20;
    const point=p=>[pad+p.x*(width-2*pad),pad+p.y*(height-2*pad)];
    ctx.strokeStyle="#838a8b";ctx.lineWidth=1;
    ctx.strokeRect(7,7,width-14,height-14);
    ctx.strokeStyle="#b2b8b6";
    for(let i=1;i<8;i++){
        const px=width*i/8,py=height*i/8;
        ctx.beginPath();ctx.moveTo(px,9);ctx.lineTo(px,height-9);ctx.stroke();
        ctx.beginPath();ctx.moveTo(9,py);ctx.lineTo(width-9,py);ctx.stroke();
    }
    ctx.strokeStyle="#586168";ctx.lineWidth=4;ctx.lineJoin="round";
    ctx.beginPath();
    map.road.forEach((p,i)=>{const [x,y]=point(p);if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y)});
    ctx.stroke();
    ctx.font="bold 19px sans-serif";ctx.textAlign="center";ctx.textBaseline="middle";
    map.markers.forEach((p,i)=>{
        const [x,y]=point(p);
        ctx.beginPath();ctx.arc(x,y,12,0,2*Math.PI);ctx.fillStyle="#252c31";ctx.fill();
        ctx.fillStyle="#edefef";ctx.fillText(String(i+1),x,y+1);
    });
    const [px,py]=point(map.player);
    ctx.save();ctx.translate(px,py);ctx.rotate(-map.player.yaw*Math.PI/180);
    ctx.beginPath();ctx.moveTo(0,-13);ctx.lineTo(8,9);ctx.lineTo(0,5);ctx.lineTo(-8,9);ctx.closePath();
    ctx.fillStyle="#743e2c";ctx.fill();ctx.strokeStyle="#edefef";ctx.lineWidth=2;ctx.stroke();ctx.restore();
    ctx.fillStyle="#252c31";ctx.fillText(map.north,width-25,24);
    ctx.restore();
}
