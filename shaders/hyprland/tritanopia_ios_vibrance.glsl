#version 300 es
precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;

/*
  tritanopia_iosish_vibrance.glsl
  - "iOS-ish" tritanopia filter (en enkel matris lik Android/SurfaceFlinger-stilen)
  - + Vibrance (SweetFX-style)
  - + lite extra pop (valfritt): saturation/contrast/blue boost

  TUNING: ändra konstanterna här uppe, spara, hyprctl reload / hyprshade toggle.
*/

// 0..1: hur hårt tritanopia-filtret ska slå
const float FILTER_INTENSITY = 0.25;

// Vibrance: 0..~0.6 (0.25-0.40 brukar kännas "iOS-pop" utan att bli clown)
const float VIB_VIBRANCE = 0.40;
const vec3  VIB_RGB_BALANCE = vec3(1.0, 1.0, 1.0);

// Extra “pop” (kan sättas till neutralt om du vill)
// Saturation boost: 1.0 = av, 1.10..1.25 = mer färg
const float SAT_BOOST = 1.15;
// Contrast: 1.0 = av, 1.03..1.10 = mer tryck
const float CONTRAST  = 1.06;
// Blue boost: 0.0 = av, 0.05..0.20 = blått blir tydligare
const float BLUE_BOOST = 0.15;

// Om allt drar rosa: sänk R lite och/eller höj B lite:
// t.ex. vec3(0.97, 1.00, 1.03)
//const vec3 RGB_BALANCE = vec3(1.0, 1.0, 1.0);
const vec3 RGB_BALANCE = vec3(0.97, 1.00, 1.03);

vec3 apply_tritanopia_filter(vec3 c) {
    // Matrix (rad-major beskrivet):
    // R' = 0.95R + 0.05G + 0.00B
    // G' = 0.00R + 0.433G + 0.567B
    // B' = 0.00R + 0.475G + 0.525B
    //
    // GLSL mat3 är column-major:
    mat3 M = mat3(
        0.95, 0.00, 0.00,   // col0
        0.05, 0.433, 0.475, // col1
        0.00, 0.567, 0.525  // col2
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

    // saturation boost
    c = vec3(luma) + (c - vec3(luma)) * SAT_BOOST;

    // contrast
    c = (c - 0.5) * CONTRAST + 0.5;

    // blue boost (mer i mörkare partier så det inte bränner highlights)
    c.b *= (1.0 + BLUE_BOOST * (1.0 - luma));

    // channel balance
    c *= RGB_BALANCE;

    return clamp(c, 0.0, 1.0);
}

void main() {
    vec4 px = texture(tex, v_texcoord);
    vec3 c  = clamp(px.rgb, 0.0, 1.0);

    c = apply_tritanopia_filter(c);
    c = apply_pop(c);
    c = apply_vibrance(c);

    fragColor = vec4(clamp(c, 0.0, 1.0), px.a);
}
