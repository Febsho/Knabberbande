shader_type spatial;
varying vec3 world;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
void vertex(){world=VERTEX;}
void fragment(){
	vec2 uv=world.xz;
	float a=texture(grain,uv*.035).r;
	float b=texture(grain,uv*.28).r;
	float c=texture(grain,uv*.004).r;
	ALBEDO=mix(vec3(.22,.24,.31),vec3(.69,.69,.76),clamp(.24*a+.25*b+.55*c+COLOR.r-.52,0.,1.));
	ROUGHNESS=1.;
}
