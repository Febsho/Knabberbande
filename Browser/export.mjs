import {ImageData} from "@napi-rs/canvas";globalThis.ImageData=ImageData
const pi=Math.PI,{sin,cos,random:R}=Math
import * as T from 'three'
import {GLTFExporter} from 'three/addons/exporters/GLTFExporter.js'
import {createCanvas,Canvas} from '@napi-rs/canvas'
import fs from 'fs'
globalThis.HTMLCanvasElement=Canvas
globalThis.document={createElement:()=>createCanvas(1024,1024)}
globalThis.FileReader=class{async readAsArrayBuffer(b){this.result=await b.arrayBuffer();this.onloadend()}}
let scene=new T.Scene()
function group(p,x=0,y=0,z=0){let a=new T.Group;p.add(a);a.position.set(x,y,z);return a}
const sphere=new T.SphereGeometry(1,16,12),cube=new T.BoxGeometry(),mats={}
function mesh(p,g,c,x,y,z,w=1,h=1,d=1){
 let a=new T.Mesh(g,c.isMaterial?c:mats[c]??=new T.MeshStandardMaterial({color:c}))
 a.position.set(x,y,z);a.scale.set(w,h,d);p.add(a);return a}
const ball=(p,c,x,y,z,w,h=w,d=w)=>mesh(p,sphere,c,x,y,z,w,h,d)
const box=(p,c,x,y,z,w,h,d)=>mesh(p,cube,c,x,y,z,w,h,d)
const cyl=(p,c,x,y,z,w,h,t=w,n=16)=>mesh(p,new T.CylinderGeometry(t,w,h,n),c,x,y,z)
const shade=new T.MeshBasicMaterial({color:0x295333,opacity:.26,transparent:true,depthWrite:false})
const shadow=(p,x,z,r)=>ball(p,shade,x,.016,z,r,.012,r*.82)
const white=0xfff9ee,pink=0xff889c,dark=0x291e34,red=0xe74736
cyl(scene,0x93d556,0,-1,0,45,2,45,96)
for(let i=0;i<60;i++){
 let a=i*2.4,r=52+R()*20
 ball(scene,i%2?0x51b99c:0x569dbc,r*sin(a),-5,r*cos(a),10,10+R()*22,11)
 if(i%3==0)for(let k=-1;k<=1;k++)ball(scene,white,r*sin(a)+k*4,17+i%8,r*cos(a),5,k?2:4,4)
}
for(let i=0;i<63;i++){
 let a=i*2.4,r=34+10*R(),p=group(scene,r*sin(a),0,r*cos(a))
 p.scale.setScalar(.6+R())
 shadow(p,0,0,2);cyl(p,0x895841,0,1,0,.4,2)
 for(let j=0;j<3;j++)cyl(p,[0x168268,0x249b64,0x52bb59][j],0,2.4+j*1.35,0,2.2-j*.4,3.8,0,9)
}
for(let i=0;i<510;i++){
 let a=R()*pi*2,r=11+R()*24,x=r*sin(a),z=r*cos(a)
 if(i%6)box(scene,i%2?0xb7e960:0x67bd48,x,.09,z,.13,.27,.11).rotation.z=R()-.5
 else{
 cyl(scene,0x398245,x,.25,z,.05,.5)
 for(let j=0;j<5;j++)ball(scene,i%4?white:pink,x+.17*sin(j*1.257),.5+.17*cos(j*1.257),z,.134)
 ball(scene,0xffaa08,x,.5,z+.1,.12)
 }}
let fan
{
 let mill=group(scene,-15,0,-1)
 cyl(mill,0xffe6bf,0,4,0,2.5,8,1.6);cyl(mill,red,0,9,0,2.2,3,0)
 fan=group(mill,0,7,2)
 for(let i=0;i<4;i++){let p=group(fan);p.rotation.z=i*pi/2;box(p,0x854435,0,2,0,.22,5,.25);box(p,white,.56,2.9,0,1,3,.13)}
 ball(fan,red,0,0,.2,.55)
}
function cheeseMap(top){
 let c=document.createElement('canvas');c.width=1024;c.height=top?1024:512
 let g=c.getContext('2d');g.fillStyle=top?'#ffdc45':'#ffb515';g.fillRect(0,0,1024,c.height)
 let spots=[]
 for(let i=0;i<160;i++){
 let x=R()*1024,y=R()*c.height,r=12+R()*50
 if(x<r||x>1024-r||y<r||y>c.height-r||spots.some(([u,v,s])=>Math.hypot(x-u,y-v)<s+r+20))continue
 spots.push([x,y,r])
 let f=g.createLinearGradient(x,y-r,x,y+r);f.addColorStop(0,'#ba5309');f.addColorStop(1,'#ff9912')
 for(let j of [4,0]){g.fillStyle=j?'#ffe269':f;g.beginPath();g.arc(x,y+j,r,0,7);g.fill()}
 }
 let m=new T.DataTexture(new Uint8Array(g.getImageData(0,0,c.width,c.height).data),c.width,c.height);m.needsUpdate=true;m.colorSpace=T.SRGBColorSpace;m.wrapS=T.RepeatWrapping;m.repeat.x=top?1:4
 return new T.MeshStandardMaterial({map:m})
}
let wheel=group(scene),side=cheeseMap(false),top=cheeseMap(true)
shadow(wheel,0,0,11)
let cheese=new T.Mesh(new T.CylinderGeometry(10,10,8,96),[side,top,top]);cheese.position.y=4;wheel.add(cheese)
for(let y of [.23,7.77])cyl(wheel,0xffbf14,0,y,0,10.05,.46,10.05,96)
function mouse(id){
 let p=group(scene),q=group(p),fur=[0xb39182,0x8892be,0xffba70,0xf5ebdf][id%4],scarf=[red,0x219eed,0x28b985,0xb35ee3,0xffb400,0xff7298,0x245171,0x86db30][id]
 shadow(p,0,0,.92)
 ball(q,fur,0,.83,0,.67,.78,.62);ball(q,white,0,.78,.34,.49,.59,.35)
 ball(q,scarf,0,1.22,0,.76,.25,.68);box(q,scarf,-.43,1,-.65,.36,.83,.15).rotation.z=-.42
 ball(q,fur,0,1.82,0,.93,.8,.82)
 for(let k of [-1,1]){
 ball(q,fur,k*.81,2.34,0,.59,.62,.31);ball(q,pink,k*.82,2.35,.17,.46,.49,.2)
 ball(q,dark,k*.405,1.93,.74,.116,.16,.1);ball(q,white,k*.39,1.99,.828,.042)
 ball(q,pink,k*.59,1.69,.64,.14,.074,.052)
 ball(q,white,k*.17,1.62,.76,.29,.226,.21)
 ball(q,pink,k*.43,.19,.24,.25,.18,.35);ball(q,fur,k*.65,.82,.29,.2,.32,.2)
 box(q,white,k*.084,1.42,.89,.15,.22,.11)
 }
 ball(q,dark,0,1.775,.973,.148,.106,.1)
 mesh(q,new T.TubeGeometry(new T.CatmullRomCurve3([[0,.5,-.4],[.4,.28,-1],[.96,.29,-1.31],[1.22,.57,-1.21]].map(v=>new T.Vector3(...v))),16,.07,8),pink,0,0,0)
 let ping=group(q,0,3.55,0);box(ping,red,0,0,0,.18,.6,.18);ball(ping,red,0,-.52,0,.11)
 return {p,q,ping}
}
const bots=[]
function bot(i){
 let p=group(scene),q=group(p),c=[red,0x44a1cf,0xae62e2,0x16b490,0xf88023][i]
 shadow(p,0,0,1)
 if(i===2){ball(q,c,0,0,0,1.3,.35,1.3);ball(q,0x93eeff,0,.28,0,.7)}
 else{
 box(q,c,0,0,0,1.45,.88,1.23)
 for(let k of [-1,1]){ball(q,dark,k*.75,-.37,0,.25,.5,.5);ball(q,white,k*.32,.4,.45,.26);ball(q,dark,k*.32,.4,.65,.13)}
 if(!i)for(let j=-2;j<=2;j++)box(q,white,j*.27,-.18,.72,.24,.46,.25)
 if(i===1)for(let j=0;j<7;j++)box(q,white,0,j*.16-.48,.74,1.4,.07,.29)
 if(i>2)cyl(q,i===3?red:dark,0,0,1.3,.58,1.7,i===3?.43:0).rotation.x=pi/2
 }
 bots.push({p,q,i})
}
async function save(n,o){o.removeFromParent();o.name=n;fs.writeFileSync('../GodotGame/'+n+'.glb',Buffer.from(await new GLTFExporter().parseAsync(o,{binary:true})))}
fan.position.set(0,0,0)
await save('Fan',fan)
await save('Cheese',wheel)
await save('Island',scene)
for(let i=0;i<8;i++){let {p,ping}=mouse(i);ping.removeFromParent();await save('Mouse'+i,p)}
for(let i=0;i<5;i++){bot(i);await save('Bot'+i,bots[i].p)}
