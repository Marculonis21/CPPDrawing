#version 450 core

in vec3 NORMAL;
in vec3 POS;
out vec4 color;

layout(binding = 0) uniform sampler2D albedoHeightSampler;
layout(binding = 4) uniform sampler2D sedimentSampler;

uniform vec3 sunPosition;
uniform bool showSediment;
uniform float sedimentRange; // height change that gets the full color

const float MESH_SIZE = 8.0;
const vec3 SAND = vec3(0.70, 0.46, 0.24);

// walk towards the sun: 0 = something is in the way, 1 = fully lit
float get_shadow(vec3 start, vec3 dir) {
    float shadow = 1.0;
    float t = 0.02;

    for (int i = 0; i < 100; i++) {
        vec3 p = start + dir*t;
        if (any(lessThan(p.xz, vec2(0))) || any(greaterThan(p.xz, vec2(MESH_SIZE)))) break;

        float gap = p.y - texture(albedoHeightSampler, p.xz/MESH_SIZE).w;
        if (gap <= 0) return 0.0;

        shadow = min(shadow, 16.0*gap/t); // near misses give a soft edge
        t += clamp(gap*0.5, 0.01, 0.05);
    }
    return shadow;
}

void main() {
    vec3 N = normalize(NORMAL);
    vec3 L = normalize(sunPosition);

    float sun = max(dot(N, L), 0.0);
    if (sun > 0) sun *= get_shadow(POS + N*0.01, L);

    // bluish light from the sky, so shadows aren't black
    vec3 sky = mix(vec3(0.08, 0.07, 0.06), vec3(0.16, 0.20, 0.28), N.y*0.5 + 0.5);
    // weak light from the opposite side of the sun, keeps the shape visible in shadows
    sky += 0.08 * max(dot(N, normalize(vec3(-L.x, 0.5, -L.z))), 0.0);

    vec3 base = SAND;
    if (showSediment) { // debug view: red = dug out, grey = unchanged, blue = settled
        float moved = clamp(texture(sedimentSampler, POS.xz/MESH_SIZE).y / sedimentRange, -1.0, 1.0);
        base = mix(vec3(0.6), moved < 0 ? vec3(0.75, 0.05, 0.03) : vec3(0.03, 0.15, 0.75), abs(moved));
    }

    // vec3 _color = SAND * (sun*vec3(1, 0.95, 0.88) + sky);
    vec3 _color = base * (sun*vec3(1, 0.95, 0.88) + sky);
    color = vec4(pow(_color, vec3(1.0/2.2)), 1);
}
