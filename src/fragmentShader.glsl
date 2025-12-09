#version 330 core            // minimal GL version support expected from the GPU

struct LightSource {
  vec3 position;
  vec3 color;
  float intensity;
  int isActive;
};

int numberOfLights = 3;
uniform LightSource lightSources[3];
// TODO: shadow maps
uniform int debugShadowMap;

struct Material {
  vec3 albedo;
  sampler2D normalMap;
  sampler2D textureMap;
  int useNormal;
  int useTexture;
  // TODO: textures
};

uniform Material material;

uniform vec3 camPos;
uniform sampler2D shadowMap[3]; // add to fragment shader
uniform int debugIndex;

in vec3 fPositionModel;
in vec3 fPosition;
in vec3 fNormal;
in vec2 fTexCoord;
in vec4 fPosLightSpace[3];

out vec4 colorOut; // shader output: the color response attached to this fragment

float pi = 3.1415927;

float ShadowCalculation(vec4 fPosLightSpace, sampler2D shadowMap) {
  float bias = 0.005;
  // perspective divide
  vec3 projCoords = fPosLightSpace.xyz / fPosLightSpace.w;
  // transform to [0,1]
  projCoords = projCoords * 0.5 + 0.5;
  // get closest depth value from light's perspective
  float closestDepth = texture(shadowMap, projCoords.xy).r;
  // depth of current fragment from light's perspective
  float currentDepth = projCoords.z;
  float shadow = currentDepth - bias > closestDepth ? 1.0 : 0.0;
  return shadow;
}

float computeShadow(int idx) {
  switch(idx) {
    case 0:
      return ShadowCalculation(fPosLightSpace[0], shadowMap[0]);
    case 1:
      return ShadowCalculation(fPosLightSpace[1], shadowMap[1]);
    case 2:
      return ShadowCalculation(fPosLightSpace[2], shadowMap[2]);
  }
  return 0.0;
}

// TODO: shadows
void main() {
  if(debugShadowMap == 1) {
    // perspective divide
    vec3 projCoords = fPosLightSpace[debugIndex].xyz / fPosLightSpace[debugIndex].w;
    projCoords = projCoords * 0.5 + 0.5;
    float depth;
    switch(debugIndex) {
      case 0:
        depth = texture(shadowMap[0], projCoords.xy).r;
        break;
      case 1:
        depth = texture(shadowMap[1], projCoords.xy).r;
        break;
      case 2:
        depth = texture(shadowMap[2], projCoords.xy).r;
        break;

    }
    //float depth = texture(shadowMap[debugIndex], projCoords.xy).r;

    colorOut = vec4(vec3(depth), 1.0); // visualize depth as grayscale
    return;
  }
  vec3 n = normalize(fNormal);
  vec3 wo = normalize(camPos - fPosition); // unit vector pointing to the camera

  vec3 radiance = vec3(0, 0, 0);
  for(int i = 0; i < numberOfLights; ++i) {
    LightSource a_light = lightSources[i];
    if(a_light.isActive == 1) { // consider active lights only
      vec3 wi = normalize(a_light.position - fPosition); // unit vector pointing to the light
      vec3 Li = a_light.color * a_light.intensity;
      vec3 albedo = material.albedo;
      float shadow = computeShadow(i);
      if(material.useNormal == 1 && material.useTexture == 1) {
        vec3 normal = texture(material.normalMap, fTexCoord).rgb;
        vec3 tex = texture(material.textureMap, fTexCoord).rgb;
        normal = normalize(normal * 2.0 - 1.0);
        radiance += (1-shadow) * Li * tex * max(dot(normal, wi), 0);
      } else if(material.useNormal == 1 && material.useTexture == 0) {
        vec3 normal = texture(material.normalMap, fTexCoord).rgb;
        normal = normalize(normal * 2.0 - 1.0);
        radiance += (1-shadow) *Li * max(dot(normal, wi), 0);
      } else if(material.useNormal == 0 && material.useTexture == 1) {
        vec3 tex = texture(material.textureMap, fTexCoord).rgb;
        tex = normalize(tex * 2.0 - 1.0);
        radiance += (1-shadow) *Li * tex * max(dot(n, wi), 0);
      } else {
        radiance += (1-shadow) *Li * albedo * max(dot(n, wi), 0);
      }
    }
  }

  colorOut = vec4(radiance, 1.0); // build an RGBA value from an RGB one
}
