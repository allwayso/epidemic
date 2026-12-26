shader_type canvas_item;
varying vec2 world_pos;
void vertex(){
	world_pos = (MODEL_MATRIX * vec4(VERTEX,0.0,1.0)).xy;
}
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float patches(vec2 p){
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=floor(world_pos);
	float n=patches(p/49.)*.7+patches(p/13.)*.24+hash(floor(p/2.))*.06;
	vec3 grass=vec3(.545,.733,.322);
	vec3 c=mix(vec3(.38,.637,.31),vec3(.66,.795,.365),floor(n*6.)/5.);
	float sparse=hash(floor(world_pos/16.));
	COLOR.rgb=c+(COLOR.rgb-grass)*(sparse<.51 ? .0 : .84);
}
