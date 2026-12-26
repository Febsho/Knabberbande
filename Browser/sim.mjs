import {stats,cost,size,perks} from './public/rules.mjs'
for(let count of [1,2,4,8]){
let s={m:Array(5).fill(0),p:Array(9).fill(0),cash:0,n:0},time=0
for(;s.n<100;s.n++){
let t=stats(s)
time+=size(s.n)*(1+.29*(count-1))/(count*.8*t.bite*(1+2*t.crit)+t.auto)/(1+2*(10+s.p[7]*2)/75)
s.cash+=size(s.n)*t.income
for(let i=0;i<5&&i*20<=s.n;i++)while(s.cash>=cost(s,i)){s.cash-=cost(s,i);s.m[i]++}
let k=s.p.map((p,i)=>[i,p]).filter(([i])=>perks[i][2]==null||s.p[perks[i][2]]>=3).sort((a,b)=>a[1]-b[1])[0][0];s.p[k]++
}
console.log(count,time/3600,s.m)}
