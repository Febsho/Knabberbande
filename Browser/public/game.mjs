import * as T from './three.module.js'
import {stats,cost,size,perks,machines} from './rules.mjs'
const $=i=>document.getElementById(i),pi=Math.PI,{sin,cos,random:R}=Math
const scene=new T.Scene(),camera=new T.PerspectiveCamera(49,1,.1,180),renderer=new T.WebGLRenderer({antialias:true})
document.body.append(renderer.domElement)
onresize=()=>{camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();renderer.setSize(innerWidth,innerHeight)}
onresize()
scene.background=new T.Color(0x87ddff);scene.fog=new T.Fog(0xbdeafa,32,93)
scene.add(new T.HemisphereLight(0xfffaff,0xffddb5,1.8))
let sun=new T.DirectionalLight(0xfff3db,2);sun.position.set(-15,24,14);scene.add(sun)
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
scene.updateMatrixWorld(true)
const batches=new Map()
scene.traverse(o=>{if(o.isMesh&&(o.geometry===sphere||o.geometry===cube)&&o.parent!==fan&&o.parent.parent!==fan){let key=o.geometry.uuid+o.material.uuid;if(!batches.has(key))batches.set(key,[]);batches.get(key).push(o)}})
for(let items of batches.values()){let batch=new T.InstancedMesh(items[0].geometry,items[0].material,items.length);items.forEach((o,i)=>{batch.setMatrixAt(i,o.matrixWorld);o.removeFromParent()});scene.add(batch)}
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
 let m=new T.CanvasTexture(c);m.colorSpace=T.SRGBColorSpace;m.wrapS=T.RepeatWrapping;m.repeat.x=top?1:4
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
let code=location.hash.slice(1).toUpperCase()
if(!/^[A-Z0-9]{6}$/.test(code))code=localStorage.bande||Math.random().toString(36).slice(2,8).toUpperCase()
location.hash=localStorage.bande=code
let ws=new WebSocket(location.origin.replace('http','ws')+'/'+code)
const send=o=>ws.readyState===1&&ws.send(JSON.stringify(o))
let music=new Audio('0.mp3'),bite=new Audio('1.mp3'),sound=true
music.loop=true;music.volume=.27;bite.volume=.23
function start(){if(sound)music.play().catch(()=>{})}
onpointerdown=start
$('sound').onclick=()=>{sound=!sound;$('sound').textContent=sound?'♫ An':'♫ Aus';if(sound)start();else music.pause()}
let me,s,points,gold=0,x=0,z=12,a=0,yaw=0,keys={},drag=false,held=false,mode,dirty='',radius=10
const mice=new Map,particles=[]
const fmt=n=>Intl.NumberFormat('de',{notation:'compact',maximumFractionDigits:1}).format(n)
let panel=$('panel')
function openMenu(m){
 mode=m;keys={};held=false;dirty='';panel.showModal()
 $('heading').textContent=['Talentbaum','Werkstatt','Deine Bande'][m]
 if(m===2){
 $('list').innerHTML='<div>Raum <b>'+code+'</b> · Bis zu 8 Mäuse teilen sich Käse, Talente und Krümel. Fortschritt wird automatisch gespeichert.</div><button id="copy">Einladungslink kopieren</button><div class=row><input maxlength=6 placeholder="Code"><button id="join">Beitreten</button><button id="new">Neuer Raum</button></div>'
 $('copy').onclick=async()=>{try{await navigator.clipboard.writeText(location.href);$('copy').textContent='Kopiert!'}catch{prompt('Link',location.href)}}
 $('join').onclick=()=>{let c=document.querySelector('input').value.toUpperCase();if(/^[A-Z0-9]{6}$/.test(c)){location.hash=c;location.reload()}}
 $('new').onclick=()=>{localStorage.removeItem('bande');location.hash='';location.reload()}
 }else renderMenu()
}
function renderMenu(){
 if(!s||!panel.open||mode===2)return
 let key=mode+'-'+s.p+s.m+machines.map((_,i)=>s.cash>=cost(s,i))+s.n
 if(key===dirty)return
 dirty=key
 let list=$('list');list.replaceChildren()
 $('heading').textContent=mode?'Werkstatt · '+fmt(s.cash)+' Krümel':'Talentbaum · '+points+' Punkte'
 list.style.gridTemplateColumns=mode?'1fr':'repeat(3,1fr)'
 for(let i of mode?[0,1,2,3,4]:[0,3,6,1,4,7,2,5,8]){
 let b=document.createElement('button'),[name,desc,parent]=perks[i],locked=parent!=null&&s.p[parent]<3
 if(mode){
 b.innerHTML='<div class=row>'+machines[i]+' × '+s.m[i]+'<span>'+(s.n<20*i?'Ab Schicht '+(20*i+1):fmt(cost(s,i))+' Krümel')+'</span></div><small>+'+fmt(stats(s).bite*.038*(1+.25*i)/((1+s.p[0]*.15)*(1+s.p[2]*.1))*(1+s.p[3]*.15)*(1+s.p[4]*.12)*(1+s.p[5]*.1))+' / s automatisch</small>'
 b.disabled=s.cash<cost(s,i)||s.n<20*i
 }else{
 b.innerHTML=(parent!=null?'↓ ':'')+name+' '+s.p[i]+'/12<small>'+desc+(locked?'<br>Benötigt '+perks[parent][0]+' 3':'')+'</small>'
 b.disabled=locked||!points||s.p[i]>=12
 }
 b.onclick=()=>send(mode?{buy:i}:{skill:i});list.append(b)
 }}
;['skills','shop','team'].forEach((id,i)=>$(id).onclick=()=>openMenu(i))
$('close').onclick=()=>panel.close()
onkeydown=e=>{start();if(panel.open)return
 keys[e.code]=true
 if(e.code==='Space')e.preventDefault()
 if(e.repeat)return
 if(e.code==='KeyT')openMenu(0)
 if(e.code==='KeyB')openMenu(1)
 if(e.code==="KeyF"){send({ping:true});if(sound){let beep=bite.cloneNode();beep.playbackRate=2;beep.play()}}
}
onkeyup=e=>keys[e.code]=false
onblur=()=>{keys={};drag=held=false}
renderer.domElement.onpointerdown=()=>drag=true
onpointermove=e=>{if(drag)yaw-=e.movementX*.006}
$('eat').onpointerdown=()=>held=true
onpointerup=()=>held=drag=false
ws.onclose=e=>{$('bonus').style.display='block';$('bonus').textContent=e.code===4001?'Raum voll':'Verbindung getrennt · Neu laden'}
ws.onmessage=e=>{
 let v=JSON.parse(e.data)
 if(v.id!=null){me=v.id;x=me%2?Math.ceil(me/2)*2:-me;return}
 s=v.s;gold=v.gold
 radius=10*Math.cbrt(1-s.n/100);wheel.scale.setScalar(radius/10);wheel.visible=!!radius
 for(let [id,m] of mice)if(!v.all.some(u=>u.id===id)){scene.remove(m.p);mice.delete(id)}
 for(let u of v.all){
 if(!mice.has(u.id))mice.set(u.id,mouse(u.id))
 let m=mice.get(u.id);m.u=u;m.ping.visible=!!u.ping
 if(u.hit){
 if(u.id===me&&sound){bite.currentTime=0;bite.play().catch(()=>{})}
 for(let i=0;i<4;i++){let p=box(scene,i%2?0xffbd11:0xfff585,u.x,1.4,u.z,.18,.18,.18);p.v=new T.Vector3(R()*6-3,R()*6,R()*6-3);particles.push(p)}
 }}
 s.m.forEach((n,i)=>{if(n&&!bots.some(o=>o.i===i))bot(i)})
 points=s.n-s.p.reduce((a,b)=>a+b,0)
 $('points').textContent=points?'+'+points:''
 $('team').textContent='🐭 '+v.all.length+'/8 · '+code
 $('cash').textContent=fmt(Math.floor(s.cash))
 $('rate').textContent='Krümel · +'+fmt(v.rate*stats(s).income)+'/s'
 $('layer').textContent=Math.min(s.n+1,100)+' / 100'
 $('title').textContent=['Gouda-Gigant','Cheddar-Klippe','Emmentaler','Parmesankern','Mondkäse','Geschafft!'][Math.floor(s.n/20)]
 $('bar').style.width=100*s.hp/size(s.n)+'%'
 $('left').textContent=fmt(Math.ceil(s.hp))+' übrig'
 $('pct').textContent=s.n+' % abgebaut'
 $('bonus').textContent=!radius?'🏆 Käse besiegt! Neue Runde im Bandenmenü':gold?'★ Goldrausch ×3 · '+Math.ceil(gold/10)+' s':Math.hypot(x,z)>radius+3?'Näher an den Käse laufen':s.cash>=25&&!s.m[0]?'B · Klappergebiss kaufen!':''
 $('bonus').style.display=$('bonus').textContent?'block':'none'
 renderMenu()
 if(mode===1&&panel.open)$('heading').textContent='Werkstatt · '+fmt(s.cash)+' Krümel'
}
const active=()=>!!(held||keys.Space)
setInterval(()=>send({x,z,a,b:active()}),60)
let prev=0
renderer.setAnimationLoop(ms=>{
 let t=ms*.001,dt=Math.min(.06,t-prev);prev=t
 let dx=+!!keys.KeyD-!!keys.KeyA,dz=+!!keys.KeyS-!!keys.KeyW,moving=dx||dz
 if(moving){a=yaw+Math.atan2(dx,dz);x+=sin(a)*dt*9;z+=cos(a)*dt*9}
 let r=Math.hypot(x,z)||.01
 let factor=Math.max(radius+.92,Math.min(39,r))/r;x*=factor;z*=factor
 if(active())a=Math.atan2(-x,-z)
 for(let [id,{p,q,u}] of mice){
 let own=id===me
 p.position.set(own?x:u.x,0,own?z:u.z);p.rotation.y=own?a:u.a
 q.position.y=Math.abs(sin(t*(u.b?17:10)))*(u.b||own&&moving?.2:.035)
 q.rotation.x=u.b?.23+.17*sin(t*21):0
 }
 for(let p of [...particles]){p.position.addScaledVector(p.v,dt);p.v.y-=16*dt;p.rotation.x+=dt*8;if(p.position.y<0){scene.remove(p);particles.splice(particles.indexOf(p),1)}}
 fan.rotation.z=t*.42
 for(let {p,q,i} of bots){let angle=t*(.22+i*.035)+i*2.4;p.position.set((radius+1.4)*sin(angle),i===2?3:.9,(radius+1.4)*cos(angle));p.rotation.y=angle+pi;q.position.y=.12*sin(t*12)}
 let back=Math.max(0,-(sin(yaw)*x+cos(yaw)*z)/Math.max(1,Math.hypot(x,z)))
 camera.position.set(x+sin(yaw)*(14-12*back),6.2+back*16,z+cos(yaw)*(14-12*back))
 camera.lookAt(x,3.55-3*back,z)
 renderer.render(scene,camera)
})
