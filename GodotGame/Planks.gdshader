shader_type spatial;
varying vec3 v;
void vertex(){v=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5);}
void fragment(){
	vec2 p=v.xz;
	float row=floor(p.x/9.0);
	float shift=fract(sin(row*78.24)*145.3);
	vec2 uv=vec2(p.x/9.,p.y/51.+shift);
	vec2 d=abs(fract(uv)-.5);
	float edge=max(d.x,(d.y-.5)*5.66+.5);
	float grain=sin(p.x*3.4+sin(p.y*.35)*.8+sin(p.y*.69+p.x*.72)*.43);
	float fine=sin(p.x*11.+2.*grain+sin(p.y*.6));
	vec3 wood=mix(vec3(.27,.115,.055),vec3(.60,.32,.15),.45*shift+.28+.05*grain+.03*fine+.11*sin(row*5.2+floor(uv.y)));
	wood*=1.-.52*smoothstep(.486,.499,edge);
	// gingham with a woven thread pattern and a stitched hem
	vec2 grid=abs(fract((p+.5)/6.)-.5);
	vec2 band=smoothstep(vec2(.245),vec2(.255),grid);
	vec3 cloth=mix(vec3(.83,.80,.70),vec3(.045,.27,.29),.5*(band.x+band.y));
	vec2 weave=sin(p*26.);
	cloth*=1.+.05*weave.x*weave.y*smoothstep(60.,15.,-VERTEX.z);
	cloth*=.97+.05*sin(p.x*.21+sin(p.y*.17)*2.);
	float hem=max(abs(p.x),abs(p.y));
	if(hem>69. && hem<73.5){cloth=vec3(.03,.2,.22);if(abs(hem-71.2)<.18 && fract((p.x+p.y)*.35)<.6){cloth=vec3(1.,.85,.6);}}
	float on=smoothstep(73.55,73.48,hem);
	float shade=smoothstep(73.4,75.4,hem);
	ALBEDO=mix(wood*mix(.55,1.,shade),cloth,on);
	ROUGHNESS=mix(.5,.95,on);
	SPECULAR=mix(.4,.1,on);
}
