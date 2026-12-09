#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
uniform float time;
out vec4 fragColor;

const float speed = 0.75;
const float rainbow_speed = 0.5;
const float zoom = 0.25;

const float aspect = 16.0 / 9.0; // your monitor's width / height

vec3 hsv2rgb(vec3 c) {
    vec3 p = abs(fract(c.xxx + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
    return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void main() {
	float t = time * speed;
	float offset = cos(v_texcoord.x - t) * zoom;

	vec2 p = vec2(v_texcoord.x + t, v_texcoord.y + offset);

	p.x = mod(p.x, 1.0);

	if (p.y < 0.0 || p.y > 1.0)
        	fragColor = vec4(0.0, 0.0, 0.0, 1.0);
    	else {
        	vec4 c = texture(tex, p);

    		// hue travels diagonally across the screen and shifts over time
    		float hue = fract(dot(v_texcoord, vec2(1.0,0.0)) - time * rainbow_speed);
    		vec3 rainbow = hsv2rgb(vec3(hue, 1.0, 1.0));

    		fragColor = vec4(mix(c.rgb, rainbow, 0.35), c.a);
		// fragColor = texture(tex, p);
	}
}
