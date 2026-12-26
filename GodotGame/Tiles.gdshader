shader_type spatial;
varying vec2 p;
void vertex(){p=VERTEX.xz;}
void fragment(){
	vec2 q=p/34.;
	float c=mod(floor(q.x)+floor(q.y),2.);
	vec2 g=abs(fract(q)-.5);
	float seam=smoothstep(.48,.49,max(g.x,g.y));
	ALBEDO=mix(mix(vec3(.10,.24,.25),vec3(.62,.50,.38),c),vec3(.12,.08,.09),seam)*.75;
	ROUGHNESS=.45;
}
