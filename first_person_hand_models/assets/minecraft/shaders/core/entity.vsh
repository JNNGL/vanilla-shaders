#version 330

#moj_import <minecraft:light.glsl>
#moj_import <minecraft:fog.glsl>
#moj_import <minecraft:dynamictransforms.glsl>
#moj_import <minecraft:projection.glsl>

in vec3 Position;
in vec4 Color;
in vec2 UV0;
in ivec2 UV1;
in ivec2 UV2;
in vec3 Normal;

uniform sampler2D Sampler0;
uniform sampler2D Sampler1;
uniform sampler2D Sampler2;

out float sphericalVertexDistance;
out float cylindricalVertexDistance;

#ifdef PER_FACE_LIGHTING
out vec4 vertexPerFaceColorBack;
out vec4 vertexPerFaceColorFront;
#else
out vec4 vertexColor;
#endif

out vec4 lightMapColor;
out vec4 overlayColor;
out vec2 texCoord0;
out vec2 texCoord1;
out vec4 corner0;
out vec4 corner1;

out vec2 distanc;

const ivec4 armUV[] = ivec4[](
    ivec4(40, 52, 36, 64), // left 
    ivec4(36, 64, 32, 52), // bottom 
    ivec4(44, 64, 48, 52), // right
    ivec4(44, 52, 40, 48), // top
    ivec4(40, 52, 44, 64), // east
    ivec4(36, 52, 40, 48)  // top
);

const ivec4 slimArmUV[] = ivec4[](
    ivec4(39, 52, 36, 64),
    ivec4(43, 64, 46, 52),
    ivec4(36, 64, 32, 52),
    ivec4(42, 52, 39, 48),
    ivec4(39, 52, 43, 64),
    ivec4(36, 52, 39, 48)
);

const bool armRotateUV[] = bool[](
    false, false, true, true, true, true
);

const bool armFlipUV[] = bool[](
    false, false, true, false, true, false
);

const bool armMirrorUV[] = bool[](
    true, false, false, false, false, false
);

bool isSlim() {
    vec4 samp1 = texture(Sampler0, vec2(54.0 / 64.0, 20.0 / 64.0));
    vec4 samp2 = texture(Sampler0, vec2(55.0 / 64.0, 20.0 / 64.0));
    return samp1.a == 0.0 ||
        (((samp1.r + samp1.g + samp1.b) == 0.0) &&
         ((samp2.r + samp2.g + samp2.b) == 0.0) &&
         samp1.a == 1.0 && samp2.a == 1.0);
}

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);

    sphericalVertexDistance = fog_spherical_distance(Position);
    cylindricalVertexDistance = fog_cylindrical_distance(Position);
    distanc = vec2(cylindricalVertexDistance);
#ifdef PER_FACE_LIGHTING
    vec2 light = minecraft_compute_light(Light0_Direction, Light1_Direction, Normal);
    vertexPerFaceColorBack = minecraft_mix_light_separate(-light, Color);
    vertexPerFaceColorFront = minecraft_mix_light_separate(light, Color);
#elif defined(NO_CARDINAL_LIGHTING)
    vertexColor = Color;
#else
    vertexColor = minecraft_mix_light(Light0_Direction, Light1_Direction, Normal, Color);
#endif

#ifndef EMISSIVE
    lightMapColor = texelFetch(Sampler2, UV2 / 16, 0);
#endif
    overlayColor = texelFetch(Sampler1, UV1, 0);

    texCoord0 = UV0;
#ifdef APPLY_TEXTURE_MATRIX
    texCoord0 = (TextureMat * vec4(UV0, 0.0, 1.0)).xy;
#endif

    texCoord1 = texCoord0;

    int part = gl_VertexID / 48 % 2;
    int face = (gl_VertexID % 48) / 4;
    int vertex = gl_VertexID % 4;
    bool slim = isSlim();

    if (ProjMat[2][3] != 0 && abs(ModelViewMat[3][3] - 1.0) < 0.001) {
        ivec4 uvData = slim ? slimArmUV[face % 6] : armUV[face % 6];
        bool rotate = armRotateUV[face % 6];
        bool flip = armFlipUV[face % 6];
        bool mirror = armMirrorUV[face % 6];

        if (part == 0) {
            if (face >= 6) uvData.xz += 16;
        } else {
            uvData += ivec4(8, -32, 8, -32);
            if (face >= 6) uvData.yw += 16;
        }

        ivec2 uv;
        switch (vertex) {
            case 0: uv = uvData.xy; break;
            case 1: uv = rotate ? uvData.xw : uvData.zy; break;
            case 2: uv = uvData.zw; break;
            case 3: uv = rotate ? uvData.zy : uvData.xw; break;
        }
        if (flip) {
            uv = uvData.xy + uvData.zw - uv;
        }
        if (mirror) {
            uv.x = uvData.x + uvData.z - uv.x;
        }

        texCoord1 = vec2(uv) / 64.0;
    }

    corner0 = corner1 = vec4(0.0);
    if (gl_VertexID % 4 == 0) corner0 = vec4(Position, 1.0);
    if (gl_VertexID % 4 == 2) corner1 = vec4(Position, 1.0);
}
