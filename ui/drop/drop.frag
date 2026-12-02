#version 440

// The liquid of SwipeBubble.qml: a film along the left edge and a drop, joined by a neck as
// long as `goo` reaches from one to the other (a smooth minimum of their distances).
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
    vec4 tint;
    vec4 shine;
};

float join(float a, float b, float k) {
    if (k <= 0.001)
        return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

void main() {
    vec2 p = qt_TexCoord0 * res;
    float y = p.y - swellAt;
    float front = (abs(y) - ripple) / 30.0;
    float edge = film + bulge * exp(-(y * y) / (spread * spread)) + rippleHigh * exp(-front * front);
    float toFilm = p.x - edge;
    vec2 q = (p - drop) / radii;
    float toDrop = (length(q) - 1.0) * min(radii.x, radii.y);
    float d = join(toFilm, toDrop, goo);
    float soft = 0.75 / dpr;
    float a = 1.0 - smoothstep(-soft, soft, d);
    // Thicker in its middle, and a glint on the drop's upper side
    float deep = clamp(-d / 9.0, 0.0, 1.0);
    vec2 g = (p - drop - vec2(-0.28, -0.34) * radii) / (radii * 0.34);
    float glint = exp(-dot(g, g)) * step(toDrop, 0.0);
    vec3 c = mix(mix(tint.rgb, shine.rgb, 0.28), tint.rgb, deep);
    c = mix(c, shine.rgb, glint * 0.42);
    fragColor = vec4(c, 1.0) * a * tint.a * qt_Opacity;
}
