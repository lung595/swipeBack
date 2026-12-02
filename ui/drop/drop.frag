#version 440

// The liquid of SwipeBubble.qml: a film along the left edge and a drop, joined by a neck as
// long as `goo` reaches from one to the other (a smooth minimum of their distances).
// Built with: qsb-qt6 --qt6 -o drop.frag.qsb drop.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // The item's size, the drop's middle and half-axes, all in px
    vec2 res;
    vec2 drop;
    vec2 radii;
    // The film's thickness, its swell toward the drop and that swell's half-height
    float film;
    float bulge;
    float spread;
    float goo;
    // The swell's middle along the edge, px
    float swellAt;
    // A ripple running out along the edge: how far from the middle, how high
    float ripple;
    float rippleHigh;
    // Device pixels in a px, for the edge's smoothing
    float dpr;
    // How opaque the liquid's body is, and how thick its meniscus, which stays dense, px
    float fill;
    float line;
    // The glint's strength, and how much light, shade and shadow give it body (0: flat)
    float gloss;
    float depth;
    // The radius of the circle blurred behind the drop, px (0: none)
    float lens;
    vec4 tint;
    vec4 shine;
};

float join(float a, float b, float k) {
    if (k <= 0.001)
        return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

float toDrop(vec2 p) {
    return (length((p - drop) / radii) - 1.0) * min(radii.x, radii.y);
}

// How far p is from the liquid's skin, px: under 0 inside
float liquid(vec2 p) {
    float y = p.y - swellAt;
    float front = (abs(y) - ripple) / 30.0;
    float edge = film + bulge * exp(-(y * y) / (spread * spread)) + rippleHigh * exp(-front * front);
    return join(p.x - edge, toDrop(p), goo);
}

void main() {
    vec2 p = qt_TexCoord0 * res;
    float d = liquid(p);
    float soft = 0.75 / dpr;
    float a = 1.0 - smoothstep(-soft, soft, d);
    // The skin's slope by hand: dFdy's sign is not the same on every backend
    vec2 n = vec2(liquid(p + vec2(1.0, 0.0)), liquid(p + vec2(0.0, 1.0))) - d;
    // Where the neck's two sides meet the slope turns over: no light or shade on that crease
    float steep = length(n);
    float lit = dot(n / max(steep, 0.0001), vec2(-0.53, -0.85)) * smoothstep(0.35, 0.9, steep);
    // Thicker in its middle; with depth its rim is lit from the upper left and shaded across
    float rim = 1.0 - clamp(-d / (3.0 * line), 0.0, 1.0);
    vec3 c = mix(tint.rgb, shine.rgb, rim * mix(0.28, 0.5 * max(lit, 0.0), depth));
    c = mix(c, tint.rgb * 0.5, rim * depth * 0.7 * max(-lit, 0.0));
    // A glint on the drop's upper side
    vec2 g = (p - drop - vec2(-0.28, -0.34) * radii) / (radii * 0.34);
    float glint = min(1.0, exp(-dot(g, g)) * step(toDrop(p), 0.0) * 0.42 * gloss);
    c = mix(c, shine.rgb, glint);
    // Seen through, its meniscus and its glint stay dense: they hold the shape
    float skin = 1.0 - smoothstep(0.5 * line, 1.5 * line, -d);
    // The blur's edge is hard, and bare where the neck joins the drop: a dense ring over it
    float off = length(p - drop) - lens;
    skin = max(skin, step(0.001, lens) * smoothstep(-1.5, -0.5, off) * (1.0 - smoothstep(line, 2.0 * line, off)));
    float body = mix(fill, fill + (1.0 - fill) * 0.75, skin);
    body += (1.0 - body) * glint;
    // A soft shadow on what is behind, there as long as the edge is wet
    float shadow = depth * 0.34 * exp(-max(d, 0.0) / (spread * 0.16)) * (1.0 - a) * clamp(film, 0.0, 1.0) * sqrt(fill);
    fragColor = (vec4(c, 1.0) * a * body * tint.a + vec4(0.0, 0.0, 0.0, shadow)) * qt_Opacity;
}
