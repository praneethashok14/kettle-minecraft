// Every option in the Shader Options menu lives here.

#define SHADOWS                      // Sun and moon shadows
const int shadowMapResolution = 1024; //[512 1024 1536 2048 3072]
const float shadowDistance = 64.0;    //[32.0 48.0 64.0 96.0 128.0]
#define SHADOW_SOFTNESS 1            //[0 1 2]
#define WARMTH 0.0                   //[0.0 0.25 0.5 0.75 1.0 1.25 1.5]
#define BRIGHTNESS 1.0               //[0.7 0.8 0.9 1.0 1.1 1.2 1.3]
#define SATURATION 0.9               //[0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.5]
#define DEPTH 1.0                    //[0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define CONTACT_SHADING
#define HAZE 1.0                     //[0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define VIGNETTE
#define BLOOM
#define BLOOM_STRENGTH 1.0           //[0.5 0.75 1.0 1.25 1.5 2.0]
#define STEAM 0.6                    //[0.0 0.2 0.4 0.6 0.8 1.0 1.5 2.0]
#define CLOUDS_SOFT
#define AURORA
#define AURORA_STRENGTH 1.0         //[0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define AURORA_STEPS 10             //[6 8 10 14 20]
#define BLINKING_STARS
#define BLACK_HOLE
#define BLACK_HOLE_SIZE 1.0          //[0.5 0.75 1.0 1.25 1.5 2.0]
#define BLACK_HOLE_DETAIL 1          //[0 1 2]
#define BLACK_HOLE_ANIMATION 1.0     //[0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0 4.0]
#define BLACK_HOLE_ROUNDS 3          //[0 1 3 6 12 30]
#define WAVING_PLANTS
#define WAVING_LEAVES
#define WATER_WAVES
#define WATER_REFLECTIONS
#define REFLECTION_STEPS 16          //[8 12 16 24 32]
#define WAVE_DETAIL 11               //[6 8 11 14 18]
#define WAVE_HEIGHT 1.0              //[0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define FOAM
#define HAND_LIGHT
#define OWN_DEPTH

const float sunPathRotation = -30.0;
const float ambientOcclusionLevel = 1.0;
const float shadowIntervalSize = 2.0;
const float shadowDistanceRenderMul = 1.0;
const bool shadowHardwareFiltering = true;

// Iris only lists an on/off option in its menu if it is tested with a plain #ifdef somewhere.
#ifdef SHADOWS
    #if defined OVERWORLD && !defined DISTANT
        #define SHADOWS_ON
    #endif
#endif
#ifdef WATER_REFLECTIONS
#endif
#ifdef CONTACT_SHADING
#endif
#ifdef AURORA
#endif
#ifdef BLACK_HOLE
#endif
#ifdef BLINKING_STARS
#endif
#ifdef FOAM
#endif
#ifdef OWN_DEPTH
#endif
#ifdef HAND_LIGHT
#endif
