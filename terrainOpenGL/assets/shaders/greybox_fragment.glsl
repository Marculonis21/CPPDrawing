#version 450 core

in vec3 NORMAL;
out vec4 color;

uniform vec3 sunPosition;

void main() {
    float diffuse = max(dot(normalize(NORMAL), normalize(sunPosition)), 0.0);
    color = vec4(vec3(0.6) * (0.2 + 0.8*diffuse), 1);
}
