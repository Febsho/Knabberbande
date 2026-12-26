shader_type spatial;
render_mode cull_back,diffuse_burley;
uniform vec4 wax : source_color=vec4(.9,.2,.15,1.);
uniform vec4 curd : source_color=vec4(1.,.85,.4,1.);
uniform vec4 deep : source_color=vec4(.95,.6,.15,1.);
uniform float marble=0.;
varying vec3 w;
varying vec3 n;
float hash(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float noise(vec3 x){
	vec3 i=floor(x);vec3 f=fract(x);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=NORMAL;}
void fragment(){
	float edge=(COLOR.r-.5)/.2;
	float soft=noise(w*.55);
	float fine=noise(w*3.1);
	float rind=smoothstep(-.62,-.5,edge+(fine-.5)*.16);
	float paste=smoothstep(-1.15,-.62,edge+(fine-.5)*.1);
	// little pores give fresh bites a crumbly look
	float pore=smoothstep(.80,.87,noise(w*2.3+7.));
	vec3 inside=mix(curd.rgb,deep.rgb,.30*soft+.12*fine);
	inside=mix(inside,deep.rgb*.86,pore*.5);
	inside=mix(inside,mix(curd.rgb,vec3(1.),.35),paste*.55);
	vec3 skin=wax.rgb*(.9+.16*soft);
	vec3 c=mix(inside,skin,rind);
	// blue veins for mouldy delicacies
	float vein=abs(noise(w*.42+noise(w*.9)*1.6)-.5);
	c=mix(c,vec3(.13,.27,.45)*(.7+.6*fine),marble*(1.-smoothstep(.015,.06+.05*fine,vein))*mix(.85,.45,rind));
	// occlusion shifts towards the warm deep colour instead of grey
	float ao=smoothstep(0.,1.,COLOR.g);
	c=mix(mix(c,deep.rgb,.45*(1.-rind))*vec3(.66,.52,.44),c,ao);
	ALBEDO=c;
	ROUGHNESS=mix(.62,.3,rind);
	SPECULAR=mix(.35,.55,rind);
	// cheap subsurface glow: light seems to creep into the curd
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.6);
	EMISSION=c*(1.-rind)*(.20+.25*rim*ao);
	NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4((vec3(noise(w*5.),noise(w*5.+9.),noise(w*5.+21.))-.5)*mix(.24,.05,rind),0.)).xyz);
}
