// tritafilter.frag — KWin-port av 3_tritanopia_som_pa_ios_plus_vibrance.glsl
//
// Bor i ~/.config/kwin-tritafilter/tritafilter.frag
// Spara filen → KWin laddar om den automatiskt (ingen omstart, ingen toggle).
// Kompilerar den inte behålls förra fungerande versionen. Fel syns med:
//   journalctl --user -b -g 'tritafilter|shader'
//
// KWin hanterar #version själv (GL 1.40 eller GLES 3.0), rör inte raden nedan.
#version 140
#include "saturation.glsl"
#include "colormanagement.glsl"

uniform sampler2D sampler;
uniform vec4 modulation;
in vec2 texcoord0;
out vec4 fragColor;

// ============================================================
// TUNING — identiska värden med hyprshade-versionen
// ============================================================

// 0..1: hur hårt tritanopia-filtret ska slå
const float FILTER_INTENSITY = 0.25;

// Vibrance: 0..~0.6 (0.25-0.40 brukar kännas "iOS-pop" utan att bli clown)
const float VIB_VIBRANCE = 0.40;
const vec3  VIB_RGB_BALANCE = vec3(1.0, 1.0, 1.0);

// Saturation boost: 1.0 = av, 1.10..1.25 = mer färg
const float SAT_BOOST = 1.15;
// Contrast: 1.0 = av, 1.03..1.10 = mer tryck
const float CONTRAST  = 1.06;
// Blue boost: 0.0 = av, 0.05..0.20 = blått blir tydligare
const float BLUE_BOOST = 0.15;

// Om allt drar rosa: sänk R lite och/eller höj B lite
const vec3 RGB_BALANCE = vec3(0.97, 1.00, 1.03);

// ============================================================
// Filterkedjan — ordagrant från hyprshade-shadern
// ============================================================

vec3 apply_tritanopia_filter(vec3 c) {
    // R' = 0.95R + 0.05G  + 0.00B
    // G' = 0.00R + 0.433G + 0.567B
    // B' = 0.00R + 0.475G + 0.525B
    // (GLSL mat3 är column-major)
    mat3 M = mat3(
        0.95, 0.00,  0.00,   // col0
        0.05, 0.433, 0.475,  // col1
        0.00, 0.567, 0.525   // col2
    );
    vec3 m = clamp(M * c, 0.0, 1.0);
    return mix(c, m, FILTER_INTENSITY);
}

vec3 apply_vibrance(vec3 color) {
    vec3 coeffVibrance = VIB_RGB_BALANCE * (-VIB_VIBRANCE);
    vec3 coefLuma = vec3(0.212656, 0.715158, 0.072186);
    float luma = dot(coefLuma, color);

    float maxc = max(color.r, max(color.g, color.b));
    float minc = min(color.r, min(color.g, color.b));
    float sat  = maxc - minc;

    vec3 p_col = (sign(coeffVibrance) * sat - 1.0) * coeffVibrance + 1.0;
    return mix(vec3(luma), color, p_col);
}

vec3 apply_pop(vec3 c) {
    vec3 coefLuma = vec3(0.212656, 0.715158, 0.072186);
    float luma = dot(coefLuma, c);

    c = vec3(luma) + (c - vec3(luma)) * SAT_BOOST;       // saturation
    c = (c - 0.5) * CONTRAST + 0.5;                      // contrast
    c.b *= (1.0 + BLUE_BOOST * (1.0 - luma));            // blue boost, mest i mörker
    c *= RGB_BALANCE;                                    // kanalbalans

    return clamp(c, 0.0, 1.0);
}

void main()
{
    vec4 px = texture(sampler, texcoord0);

    // KWins offscreen-textur är sRGB-kodad RGBA8 med premultiplicerad alfa —
    // alltså exakt samma sorts värden som hyprshade såg, bortsett från alfan.
    // Avpremultiplicera, kör filtret, premultiplicera tillbaka.
    float a = px.a;
    vec3 c = clamp(px.rgb / max(a, 0.0001), 0.0, 1.0);

    c = apply_tritanopia_filter(c);
    c = apply_pop(c);
    c = apply_vibrance(c);

    px = vec4(clamp(c, 0.0, 1.0) * a, a);

    // Härifrån: KWins vanliga färghantering (ICC-profil, EDR, 10-bit, Night Light).
    px = sourceEncodingToNitsInDestinationColorspace(px);
    px = adjustSaturation(px);
    px *= modulation;
    fragColor = nitsToDestinationEncoding(px);
}
