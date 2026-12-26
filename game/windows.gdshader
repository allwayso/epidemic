shader_type canvas_item;
// Only the three dedicated glass colours in the original facade palette.
uniform float dusk : hint_range(0.0, 1.0) = 0.0;
void fragment(){
	vec3 pane = texture(TEXTURE,UV).rgb;
	vec3 warm = vec3(0.);
	if (distance(pane,vec3(66.,118.,149.)/255.) < .005) warm=vec3(.97,.55,.18);
	if (distance(pane,vec3(99.,180.,193.)/255.) < .005) warm=vec3(1.,.81,.36);
	if (distance(pane,vec3(155.,225.,222.)/255.) < .005) warm=vec3(1.,.95,.68);
	if (warm.r>.5) COLOR.rgb=mix(COLOR.rgb,warm,dusk);
}
