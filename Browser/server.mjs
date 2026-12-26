import http from 'node:http'
import fs from 'node:fs'
import {WebSocketServer} from 'ws'
import {stats,size,cost,perks} from './public/rules.mjs'
fs.mkdirSync('saves',{recursive:true})
const app=http.createServer((req,res)=>{
 let path=req.url.split('?')[0].slice(1)||'index.html'
 if(!/^[\w.-]+\.(html|woff2|css|mjs|mp3|js)$/.test(path))return res.writeHead(404).end()
 fs.readFile(path.startsWith('three.')?'node_modules/three/build/'+path:'public/'+path,(err,data)=>{
 if(err)return res.writeHead(404).end()
 res.setHeader('Content-Type',path.endsWith('js')?'text/javascript':path.endsWith('css')?'text/css':path.endsWith('mp3')?'audio/mpeg':'text/html')
 res.end(data)})
})
const rooms=new Map()
function save(r){fs.writeFileSync(r.file+'.tmp',JSON.stringify(r.s));fs.renameSync(r.file+'.tmp',r.file)}
new WebSocketServer({server:app,maxPayload:512}).on('connection',(w,req)=>{
 const code=req.url.slice(1)
 if(!/^[A-Z0-9]{6}$/.test(code))return w.close()
 const file='saves/'+code+'.json'
 if(!rooms.has(code))rooms.set(code,{file,players:new Map(),s:fs.existsSync(file)?JSON.parse(fs.readFileSync(file)):{n:0,hp:size(0),cash:0,m:Array(5).fill(0),p:Array(9).fill(0)},time:0,gold:0})
 let r=rooms.get(code),s=r.s,id=0
 while(r.players.has(id))id++
 if(id>=8)return w.close(4001)
 let u={id,x:0,z:0,a:Math.PI,b:false}
 r.players.set(id,{w,u})
 w.send(JSON.stringify({id}))
 w.on('close',()=>{r.players.delete(id);if(!r.players.size){save(r);rooms.delete(code)}})
 w.on('message',raw=>{
 let v;try{v=JSON.parse(raw)}catch{return}
 if(!v||s.n>=100)return
 if([v.x,v.z,v.a].every(Number.isFinite)&&Math.hypot(v.x,v.z)<42)Object.assign(u,{x:v.x,z:v.z,a:v.a,b:!!v.b,j:!!v.j})
 let i=v.buy
 if(Number.isInteger(i)&&i>=0&&i<5&&s.n>=20*i&&s.cash>=cost(s,i)){s.cash-=cost(s,i);s.m[i]++}
 i=v.skill
 if(Number.isInteger(i)&&perks[i]&&s.p[i]<12&&s.n>s.p.reduce((a,b)=>a+b,0)&&(perks[i][2]==null||s.p[perks[i][2]]>=3))s.p[i]++
 if(v.ping)u.ping=25
 })
})
setInterval(()=>{for(let r of rooms.values()){
 let {s,players}=r,all=[...players.values()].map(o=>o.u)
 r.time++
 if(r.time%750===600)r.gold=100+s.p[7]*20
 if(r.gold)r.gold--
 let t=stats(s),power=t.auto
 for(let u of all){
 if(u.ping)u.ping--
 u.hit=0
 if(s.n<100&&u.b&&Math.hypot(u.x,u.z)<=10*Math.cbrt(1-s.n/100)+3&&r.time%3===0){
 u.hit=t.bite*.3*(Math.random()<t.crit?3:1)
 power+=10*u.hit
 }}
 let rate=power*(r.gold?3:1)/(1+.29*(players.size-1))
 if(s.n<100){
 let delta=Math.min(s.hp,rate/10)
 s.cash+=delta*t.income;s.hp-=delta
 if(s.hp<=0){s.hp=++s.n<100?size(s.n):0;save(r)}
 }
 let msg=JSON.stringify({s,all,gold:r.gold,rate})
 for(let {w} of players.values())if(w.bufferedAmount<50000)w.send(msg)
 if(r.time%50===0)save(r)
}},100)
app.listen(process.env.PORT||3000)
