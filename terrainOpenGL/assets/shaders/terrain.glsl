#version 450 core
layout(local_size_x = 32, local_size_y = 32, local_size_z = 1) in;

layout(rgba32f, binding = 0) uniform image2D albedoHeightSampler;
layout(rgba32f, binding = 1) uniform image2D normalSampler;

uniform int tTextureSize;

uniform float waterLevel;
uniform float sandLevel;
uniform float grassLevel;

uniform vec3 sunPosition;

const vec3 sandColor = vec3(226/255.0, 202/255.0, 118/255.0);
const vec3 grassColor = vec3(60/255.0, 65/255.0, 3/255.0);
const vec3 rockColor = vec3(130/255.0, 131/255.0, 133/255.0);

float get_height(vec2 coords)
{
    return imageLoad(albedoHeightSampler, ivec2(coords)).w;
}

float hash(vec2 uv)
{
	return fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
}

/* vec4 get_shadows(vec4 color, vec3 startPos, vec3 sunPos) */
/* { */
/*     //what about doing shadows the opposite way?? FROM SUN TO THE TERRAIN - */
/*     //might be better for the occlusion */

/*     startPos.x = startPos.x / tTextureSize; */
/*     startPos.z = startPos.z / tTextureSize; */
    
/*     const float maxSteps = 300; */
/*     const float minStep = 1/512.0; */

/*     startPos.y = startPos.y; */

/*     vec3 dir = normalize(sunPos - startPos); */
/*     /1* dir.y = dir.y; *1/ */
/*     vec3 pos = startPos; */
/*     float height = pos.y; */

/*     for (int i = 1; i < maxSteps; i++) */
/*     { */
/*         pos += dir*max((pos.y-height)*0.01, minStep); */

/*         if(pos.y > 1 || pos.x > 1 || pos.z > 1 || pos.x < 0 || pos.z < 0) { */
/*             break; */
/*         } */

/*         height = get_height(pos.xz*tTextureSize); */

/*         if(height >= pos.y) { */
/*             color.rgb = color.rgb * (1.0-((maxSteps-i)/(maxSteps*1.5))); */
/*             color.a = color.a     / (1.0-((maxSteps-i)/(maxSteps*1.3))); */
/*             break; */
/*         } */
/*     } */
/*     return color; */
/* } */

vec3 get_color(vec2 coords, vec3 normal)
{
    float slope = 1 - normal.y;

    float grassW = 1 - clamp((slope - 0.5)/ 0.5, 0.0, 1.0);
    return grassColor * grassW + rockColor * (1-grassW);

    vec3 color = vec3(0);
    float height = get_height(coords);

    if(height <= waterLevel-0.005) {
        color = vec3(mix(vec3(0,0,0.4), sandColor, exp(-1.2*waterLevel/height)));
    }
    else {

      float _height = height + (hash(coords)*2 - 1)*0.01;

      if (_height < sandLevel) {
          color = sandColor;
      }
      else if (_height < grassLevel) {
          color = grassColor;
      }
      else {
          color = rockColor;
      }
    }

    return color;
}

vec3 get_normal(vec2 coords) {

    vec2 vx10 = coords.x == tTextureSize-1 ? coords : vec2(coords + vec2(1, 0));
    vec2 vx11 = coords.x == 0              ? coords : vec2(coords + vec2(-1, 0));

    vec2 vy10 = coords.y == tTextureSize-1 ? coords : vec2(coords + vec2(0, 1));
    vec2 vy11 = coords.y == 0              ? coords : vec2(coords + vec2(0, -1));

    vec2 vx20 = (coords.x == 0 || coords.y == 0)                           ? coords : vec2(coords + vec2(-1, -1));
    vec2 vx21 = (coords.x == tTextureSize-1 || coords.y == tTextureSize-1) ? coords : vec2(coords + vec2(1, 1));

    vec2 vy20 = (coords.x == tTextureSize-1 || coords.y == 0)              ? coords : vec2(coords + vec2(1, -1));
    vec2 vy21 = (coords.x == 0 || coords.y == tTextureSize-1)              ? coords : vec2(coords + vec2(-1, 1));

    float heightScale = tTextureSize / 8.0; // mesh 8 units wide

    vec3 x10 = vec3(vx10.x, heightScale*get_height(vx10), vx10.y);
    vec3 x11 = vec3(vx11.x, heightScale*get_height(vx11), vx11.y);

    vec3 y10 = vec3(vy10.x, heightScale*get_height(vy10), vy10.y);
    vec3 y11 = vec3(vy11.x, heightScale*get_height(vy11), vy11.y);

    vec3 x20 = vec3(vx20.x, heightScale*get_height(vx20), vx20.y);
    vec3 x21 = vec3(vx21.x, heightScale*get_height(vx21), vx21.y);

    vec3 y20 = vec3(vy20.x, heightScale*get_height(vy20), vy20.y);
    vec3 y21 = vec3(vy21.x, heightScale*get_height(vy21), vy21.y);

    vec3 x1 = x10 - x11;
    vec3 y1 = y10 - y11;
    vec3 x2 = x20 - x21;
    vec3 y2 = y20 - y21;

    vec3 N0 = cross(x1, y1);
    vec3 N1 = cross(x2, y2);

    return -normalize(N0+N1);
}

float get_slope(vec2 coords) {
    float last = tTextureSize - 1;
    float h = get_height(coords);

    float lowest = h;
    lowest = min(lowest, get_height(vec2(max(coords.x - 1, 0), coords.y)));
    lowest = min(lowest, get_height(vec2(min(coords.x + 1, last), coords.y)));
    lowest = min(lowest, get_height(vec2(coords.x, max(coords.y - 1, 0))));
    lowest = min(lowest, get_height(vec2(coords.x, min(coords.y + 1, last))));

    float drop = (h - lowest) * tTextureSize / 8.0; // mesh 8 units wide
    return drop / sqrt(1.0 + drop*drop);
}

void main()
{
    vec2 coords = gl_GlobalInvocationID.xy;

    vec3 normal = get_normal(coords);
    float slope = get_slope(coords);
    vec4 albedoHeight = vec4(get_color(coords, normal).rgb, get_height(coords));

    imageStore(albedoHeightSampler, ivec2(coords), albedoHeight);
    imageStore(normalSampler, ivec2(coords), vec4(normal, slope));
}
