#version 450 core

layout(local_size_x = 32, local_size_y = 32, local_size_z = 1) in;

layout(rgba32f, binding = 2) uniform image2D waterTextureSampler;
layout(rgba32f, binding = 3) uniform image2D waterFlowSampler;
layout(rgba32f, binding = 4) writeonly uniform image2D sedimentSampler;
layout(rgba32f, binding = 5) readonly uniform image2D sedimentTmpSampler;

uniform int tTextureSize;
uniform int wTextureSize;

uniform float timeStep;

void main()
{
    vec2 coords = gl_GlobalInvocationID.xy;

    vec4 sedimentTexture = imageLoad(sedimentTmpSampler, ivec2(coords));

    const ivec2 L = ivec2(coords+vec2(-1, 0));
    const ivec2 U = ivec2(coords+vec2( 0, 1));
    const ivec2 R = ivec2(coords+vec2( 1, 0));
    const ivec2 D = ivec2(coords+vec2( 0,-1));

    float in_flowL = coords.x == 0              ? 0 : imageLoad(waterFlowSampler, L).b;
    float in_flowU = coords.y == wTextureSize-1 ? 0 : imageLoad(waterFlowSampler, U).a;
    float in_flowR = coords.x == wTextureSize-1 ? 0 : imageLoad(waterFlowSampler, R).r;
    float in_flowD = coords.y == 0              ? 0 : imageLoad(waterFlowSampler, D).g;

    vec4 outFlow = imageLoad(waterFlowSampler, ivec2(coords));
    //    g
    //    ^ 
    // r < > b
    //    v
    //    a

    vec2 vel = imageLoad(waterTextureSampler, ivec2(coords)).xy;

    vec2 sampleCoord = clamp(coords - vel*timeStep, vec2(0), vec2(wTextureSize-1));

    ivec2 p0 = ivec2(floor(sampleCoord));
    ivec2 p1 = min(p0 + 1, ivec2(wTextureSize-1));
    vec2 f = fract(sampleCoord);

    float s00 = imageLoad(sedimentTmpSampler, p0).w;
    float s10 = imageLoad(sedimentTmpSampler, ivec2(p1.x, p0.y)).w;
    float s01 = imageLoad(sedimentTmpSampler, ivec2(p0.x, p1.y)).w;
    float s11 = imageLoad(sedimentTmpSampler, p1).w;

    // bilinear interpolation
    float newSed = mix(mix(s00, s10, f.x), mix(s01, s11, f.x), f.y);

    imageStore(sedimentSampler, ivec2(coords), vec4(sedimentTexture.rgb,newSed));
}
