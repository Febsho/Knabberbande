shader_type sky;
float hash(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.1030,.0973));
	v+=dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
float cloud(vec2 p){
	return .55*noise(p)+.25*noise(p*2.15)+.15*noise(p*4.52)+.05*noise(p*9.);
}
void sky(){
	vec3 d=EYEDIR;
	vec2 uv=vec2(atan(d.x,-d.z),asin(d.y));
	float fog=cloud(uv*4.+13.);
	vec3 col=mix(vec3(.016,.022,.068),vec3(.18,.22,.40),exp(-max(0.,d.y)*7.));
	col+=vec3(.10,.10,.26)*pow(fog,2.)+vec3(.05,.13,.21)*smoothstep(.42,.85,cloud(uv*9.))*fog;
	vec2 s=uv*102.;
	float spark=hash(floor(s));
	col+=vec3(.85,.91,1.)*smoothstep(.87,1.,spark)*(1.-smoothstep(.015,.13,length(fract(s)-.5)));
	vec3 axis=normalize(vec3(-.70,.39,-1.));
	vec3 u=normalize(cross(axis,vec3(0,1,0)));
	vec2 q=vec2(dot(d,u),dot(d,cross(u,axis)))/.123;
	q=mat2(vec2(.95,.31),vec2(-.31,.95))*q;
	float r=length(q);
	if(dot(d,axis)>0.0){
		float ring=length(q*vec2(1.,4.7));
		col+=vec3(.12,.25,.32)*exp(-abs(r-1.)*8.);
		if (r<1.){
			vec3 n=vec3(q,sqrt(1.-r*r));
			float f=cloud(q*vec2(3.,16.)+cloud(q*3.));
			vec3 gas=mix(vec3(.11,.52,.68),vec3(.84,.97,1.),smoothstep(.32,.68,f));
			col=gas*max(.18,dot(n,normalize(vec3(.7,.5,.5))))+vec3(.24,.62,.84)*pow(r,9.);
		}
		if((r>1. || q.y<0.) && ring>1.33 && ring<1.97){
			col=mix(col,vec3(.98,.85,.67),(.46+.2*sin(ring*105.))*(1.-smoothstep(1.81,1.98,ring)));
		}
	}
	COLOR=col;
}
