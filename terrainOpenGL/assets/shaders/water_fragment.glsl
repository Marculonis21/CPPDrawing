#version 450 core

in vec2 UV;
in vec3 POS;

// Ouput data
/* flat in vec3 COLOR; */
out vec4 color;

layout(binding = 0) uniform sampler2D albedoHeightSampler;
layout(binding = 2) uniform sampler2D waterTextureSampler;
layout(binding = 3) uniform sampler2D waterFlowSampler;
layout(binding = 4) uniform sampler2D sedimentSampler;

uniform vec3 cameraPos;
uniform vec3 sunPosition;
uniform bool showFlow;

const float sizeOfMesh = 8.0;
const float HEIGHTMULT = 1.0;

float get_height(vec2 uv) {
    return texture(albedoHeightSampler, uv).w + texture(waterTextureSampler, uv).w;
}

float get_depth(vec2 uv) {
    return texture(waterTextureSampler, uv).w;
}

vec3 get_terrain_color(vec2 uv)
{
    return texture(albedoHeightSampler, uv).rgb;
}

/* vec4 get_shadows(vec4 color, vec3 startPos, vec3 sunPos) */
/* { */
/*     //what about doing shadows the opposite way?? FROM SUN TO THE TERRAIN - */
/*     //might be better for the occlusion */
    
/*     const float maxSteps = 200; */
/*     const float minStep = 0.0025; */

/*     vec3 dir = normalize(sunPos - startPos); */
/*     vec3 pos = startPos + dir*0.001; */
/*     float height = pos.y; */

/*     for (int i = 1; i < maxSteps; i++) */
/*     { */
/*         /1* pos += dir*max((pos.y-height)*0.05, minStep); *1/ */
/*         pos += dir*minStep; */

/*         height = HEIGHTMULT*get_height(pos.xz); */

/*         if(height >= pos.y) */
/*         { */
/*             /1* color.rgb = color.rgb * (1.0-((maxSteps-i)/(maxSteps*1.5))); *1/ */
/*             color.rgb = color.rgb * 0.5; */
/*             color.a = color.a     / (1.0-((maxSteps-i)/(maxSteps*1.3))); */
/*             break; */
/*         } */
/*     } */

/*     return color; */
/* } */

float get_depth(vec3 startPos, vec3 dir)
{
    vec3 pos = startPos;
    float height = 0;
    const float step = 0.01;
    const int maxSteps = 50;

    for (int i = 1; i < maxSteps; i++) {
        pos += dir * step;

        height = HEIGHTMULT*texture(albedoHeightSampler, pos.xz/sizeOfMesh).w;

        if(height >= pos.y){
            return step*i;
        }
    }
    return maxSteps*step;
}

vec4 get_reflection(vec3 startPos, vec3 dir)
{
    const float maxSteps = 200;
    const float step = 0.01;

    vec3 pos = startPos + dir*0.001;

    for (int i = 0; i < maxSteps; i++)
    {
        pos += dir*step;

        if(pos.y > 1*HEIGHTMULT) {
            break;
        }

        float height = get_height(pos.xz);

        if(height > pos.y)
        {
            /* return vec4(1,0,0,1); */
            return vec4(get_terrain_color(pos.xz),1);
        }
    }

    return vec4(0.2,0.2,0.5,1);
}

vec3 get_normal(vec2 uv)
{
    // const float e = 1.0/2048.0;
    float e = 1.0/textureSize(waterTextureSampler, 0).x; // one cell
    float dx = get_height(uv + vec2(e, 0)) - get_height(uv - vec2(e, 0));
    float dz = get_height(uv + vec2(0, e)) - get_height(uv - vec2(0, e));
    return normalize(vec3(-dx, 2.0*e*sizeOfMesh, -dz));
}

void main(){
    float depth = get_depth(UV);
    if (depth < 0.0003) discard;

    if (showFlow) { // debug view
        color = vec4(texture(waterFlowSampler, UV).rgb, 1);
        return;
    }

    vec3 N = get_normal(UV);
    vec3 V = normalize(cameraPos - POS);
    vec3 L = normalize(sunPosition);

    // deeper water is darker and less see-through
    float thickness = 1.0 - exp(-depth*60.0);
    vec3 water = mix(vec3(0.25, 0.55, 0.60), vec3(0.05, 0.20, 0.32), thickness);

    // more sky reflection at flat viewing angles
    float fresnel = 0.02 + 0.98*pow(1.0 - max(dot(N, V), 0.0), 5.0);
    water = mix(water, vec3(0.60, 0.70, 0.80), fresnel);

    float glint = pow(max(dot(N, normalize(V + L)), 0.0), 200.0);

    float edge = smoothstep(0.0003, 0.002, depth); // fades out at the shore
    color = vec4(water + glint, max(max(thickness, fresnel), glint)*edge);
}
