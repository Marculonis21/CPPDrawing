#version 450 core

layout(local_size_x = 32, local_size_y = 32, local_size_z = 1) in;

layout(rgba32f, binding = 0) uniform image2D albedoHeightSampler;
layout(rgba32f, binding = 2) uniform image2D waterTextureSampler;
layout(rgba32f, binding = 3) uniform image2D waterFlowSampler;

uniform int tTextureSize;
uniform int wTextureSize;

uniform float timeStep;
uniform float friction;

const float L_CELL = 1;
const float L_PIPE = 1; 
const float G = 9.81;
// const float CELLS_PER_UNIT = 256.0; // 2048 cells / mesh 8 units wide

void main()
{
    vec2 coords = gl_GlobalInvocationID.xy;
    float tHeight = imageLoad(albedoHeightSampler, ivec2(coords)).w;
    float wHeight = imageLoad(waterTextureSampler, ivec2(coords)).w;

    vec4 flow = imageLoad(waterFlowSampler, ivec2(coords));
    //    g
    //    ^ 
    // r < > b
    //    v
    //    a
    //    TODO: POSSIBLE EXTENSION TO 8 neighbors


    const ivec2 L = ivec2(coords+vec2(-1, 0));
    const ivec2 U = ivec2(coords+vec2( 0, 1));
    const ivec2 R = ivec2(coords+vec2( 1, 0));
    const ivec2 D = ivec2(coords+vec2( 0,-1));
    
    float tHeightL = coords.x == 0              ? tHeight : imageLoad(albedoHeightSampler, L).w;
    float tHeightU = coords.y == tTextureSize-1 ? tHeight : imageLoad(albedoHeightSampler, U).w;
    float tHeightR = coords.x == tTextureSize-1 ? tHeight : imageLoad(albedoHeightSampler, R).w;
    float tHeightD = coords.y == 0              ? tHeight : imageLoad(albedoHeightSampler, D).w;

    // closed edge: outside the map has the same water height, so nothing flows there
    // float wHeightL = coords.x == 0              ? wHeight : imageLoad(waterTextureSampler, L).w;
    // float wHeightU = coords.y == wTextureSize-1 ? wHeight : imageLoad(waterTextureSampler, U).w;
    // float wHeightR = coords.x == wTextureSize-1 ? wHeight : imageLoad(waterTextureSampler, R).w;
    // float wHeightD = coords.y == 0              ? wHeight : imageLoad(waterTextureSampler, D).w;

    // open edge: outside the map is dry ground of the same height
    float wHeightL = coords.x == 0              ? 0 : imageLoad(waterTextureSampler, L).w;
    float wHeightU = coords.y == wTextureSize-1 ? 0 : imageLoad(waterTextureSampler, U).w;
    float wHeightR = coords.x == wTextureSize-1 ? 0 : imageLoad(waterTextureSampler, R).w;
    float wHeightD = coords.y == 0              ? 0 : imageLoad(waterTextureSampler, D).w;

    float dh_L = tHeight+wHeight - tHeightL-wHeightL;
    float dh_U = tHeight+wHeight - tHeightU-wHeightU;
    float dh_R = tHeight+wHeight - tHeightR-wHeightR;
    float dh_D = tHeight+wHeight - tHeightD-wHeightD;

    float a_L = (G * dh_L) / L_PIPE;
    float a_U = (G * dh_U) / L_PIPE;
    float a_R = (G * dh_R) / L_PIPE;
    float a_D = (G * dh_D) / L_PIPE;

    // float A_PIPE = (wHeight+tHeight)*50;
    // const float A_PIPE = 50;
    // Muck eq. 3.16, scaled because L_CELL is 1 here instead of 1/CELLS_PER_UNIT
    // capped to stay stable: unstable above 1/(4*G*timeStep^2), about 4080
    // float CELLS_PER_UNIT = tTextureSize / 8.0; // mesh 8 units wide
    // float A_PIPE = min(CELLS_PER_UNIT*CELLS_PER_UNIT*wHeight, 3000);
    const float A_PIPE = 1000;

    // closed edge: no slip - no water can flow out of the grid
    // flow.r = coords.x == 0              ? 0 : max(0, flow.r + timeStep*A_PIPE*a_L);
    // flow.g = coords.y == wTextureSize-1 ? 0 : max(0, flow.g + timeStep*A_PIPE*a_U);
    // flow.b = coords.x == wTextureSize-1 ? 0 : max(0, flow.b + timeStep*A_PIPE*a_R);
    // flow.a = coords.y == 0              ? 0 : max(0, flow.a + timeStep*A_PIPE*a_D);

    // open edge - water (and the soil in it) can leave the grid
    flow.r = max(0, flow.r + timeStep*A_PIPE*a_L);
    flow.g = max(0, flow.g + timeStep*A_PIPE*a_U);
    flow.b = max(0, flow.b + timeStep*A_PIPE*a_R);
    flow.a = max(0, flow.a + timeStep*A_PIPE*a_D);

    // friction with the ground
    float q = length(vec2(flow.b - flow.r, flow.g - flow.a)); // how much water moves
    float d = max(wHeight, 1e-4);                             
    flow /= 1 + timeStep*friction*q/(d*d);

    // distance of points (1*1 for now)
    float fSum = flow.r+flow.g+flow.b+flow.a;

    // float K = min(1, (wHeight*1*1)/((fSum)*timeStep));
    // outflow dampening
    float K = clamp((wHeight*L_CELL*L_CELL)/max(fSum*timeStep, 1e-6), 0.0f, 0.995f);

    // imageStore(waterTextureSampler, ivec2(coords), vec4(0,0,0, wHeight));
    imageStore(waterFlowSampler, ivec2(coords), K*flow);
}
