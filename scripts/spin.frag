#version 300 es
precision highp float;
in vec2 v_texcoord;
uniform sampler2D tex;
uniform float time;
out vec4 fragColor;

const float speed  = 25.0;       // degrees per second, negative = other direction
const float aspect = 16.0 / 9.0; // your monitor's width / height
float zoom = 1.7 / sqrt(1.0 + aspect * aspect);

void main() {
    float a = radians(mod(time * speed, 360.0));
    // smallest zoom at which the whole screen stays visible at every angle

    vec2 p = v_texcoord - 0.5;
    p.x *= aspect;
    p = vec2(cos(a)*p.x - sin(a)*p.y, sin(a)*p.x + cos(a)*p.y);
    p /= zoom;
    p.x /= aspect;
    p += 0.5;

    if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0)
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
    else
        fragColor = texture(tex, p);
}
