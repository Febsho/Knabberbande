export const perks=[
['Stahlzähne','+15 % Bisskraft'],['Doppelbiss','+5 % Chance auf dreifachen Biss',0],['Fressrausch','+10 % Bisskraft',1],
['Federwerk','+15 % Automatik'],['Turboöl','+12 % Automatik',3],['Fließband','+10 % Automatik',4],
['Krümelkonto','+10 % Einkommen'],['Zuckerschock','+2 s Goldrausch',6],['Teamgeist','+6 % auf alles',7]]
export const machines=['Klappergebiss','Reiben-Rover','Fondue-UFO','Gouda-Laser','Mondbohrer']
export const size=n=>Math.round((45+Math.min(n,10)*71+n**2*3)*1.21**n)
export const cost=(s,i)=>Math.ceil(25*1.21**(i*20+s.m[i]*2))
export function stats(s){
 let [a,b,c,d,e,f,g,h,j]=s.p,k=1.21**s.n*(1+j*.06)
 return {bite:k*(1+a*.15)*(1+c*.1),crit:b*.05,income:1+g*.1,auto:k*s.m.reduce((v,m,i)=>v+m*(1+i*.25),0)*.038*(1+d*.15)*(1+e*.12)*(1+f*.1)}
}
