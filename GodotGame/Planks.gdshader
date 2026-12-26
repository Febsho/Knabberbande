shader_type spatial;
varying vec2 p;
uniform float radius=60.0;
void vertex(){p=VERTEX.xz;}
void fragment(){
	float row=floor(p.x/9.0);
	float shift=fract(sin(row*78.24)*145.3);
	vec2 uv=vec2(p.x/9.,p.y/51.+shift);
	vec2 d=abs(fract(uv)-.5);
	float edge=max(d.x,(d.y-.5)*5.66+.5);
	float v=sin(p.x*3.4+sin(p.y*.35)*.8+sin(p.y*.69+p.x*.72)*.43);
	float w=sin(p.x*11.+2.*v+sin(p.y*.6));
	vec3 wood=mix(vec3(.30,.135,.064),vec3(.62,.346,.164),.45*shift+.28+.04*v+.02*w+.11*sin(row*5.2+floor(uv.y)));
	wood*=1.-.52*smoothstep(.486,.499,edge);
	vec2 grid=abs(fract((p+.5)/6.)-.5);
	vec2 band=smoothstep(vec2(.245),vec2(.255),grid);
	vec3 cloth=mix(vec3(.97,.819,.59),vec3(.62,.033,.02),.5*(band.x+band.y));
	float hem=max(abs(p.x),abs(p.y));
	if(hem>71. && hem<73.5){cloth=vec3(.54,.034,.022);if(hem>72. && hem<72.2){cloth=vec3(1.,.75,.48);}}
	ALBEDO=mix(cloth,wood,smoothstep(73.48,73.55,hem))*(.52+.48*smoothstep(radius-1.,radius+3.,length(p)));
	ROUGHNESS=.86;
}
