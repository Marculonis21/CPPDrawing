#version 450 core

layout(local_size_x = 32, local_size_y = 32, local_size_z = 1) in;

layout(rgba32f, binding = 0) writeonly uniform image2D albedoHeightSampler;
layout(rgba32f, binding = 6) readonly uniform image2D heightTmpSampler;

uniform int tTextureSize;
uniform float maxSlope; 

const float RATE = 0.05; 


void main()
{
    ivec2 coords = ivec2(gl_GlobalInvocationID.xy);
    vec4 cell = imageLoad(heightTmpSampler, coords);
    float cellSize = 8.0 / tTextureSize; // mesh 8 units wide

    float change = 0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            ivec2 n = coords + ivec2(x, y);
            if (n == coords
                || any(lessThan(n, ivec2(0)))
                || any(greaterThanEqual(n, ivec2(tTextureSize)))) continue;

            float maxDiff = maxSlope * cellSize * length(vec2(x, y));
            float diff = imageLoad(heightTmpSampler, n).w - cell.w;
            change += sign(diff) * max(abs(diff) - maxDiff, 0.0);
        }
    }

    imageStore(albedoHeightSampler, coords, vec4(cell.rgb, cell.w + RATE*change));
}
