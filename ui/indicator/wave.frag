#version 440

// The edge's line of SwipeBubble.qml: a sine drawn from `gap` to `reach` each way from the
// middle, calm at its four ends, with the swell a release sends out along it. Drawn here and
// not as a path: a path this long was rebuilt on every frame the wave ran.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // The item's size, px
    vec2 res;
    // The line's place across, its middle along the edge, where it starts and ends each way
    // from there, px
    float x0;
    float mid;
    float gap;
    float reach;
    // The wave: its height, 2 pi over its length, and its travel (radians)
    float swell;
    float pitch;
    float travel;
    // The swell sent out: its height, how far from the middle
    float pulse;
    float pulseAt;
    // Half the line's thickness, px, and device pixels in a px for its smoothing
    float thick;
    float dpr;
    vec4 tint;
};

void main()
{
    vec2 p = qt_TexCoord0 * res;
    float y = abs(p.y - mid);
    float calm = clamp((y - gap) / 20.0, 0.0, 1.0) * clamp((reach - y) / 20.0, 0.0, 1.0);
    float bump = (y - pulseAt) / 46.0;
    float high = (swell + pulse * exp(-bump * bump)) * calm;
    float turn = pitch * y - travel;
    float slope = high * pitch * cos(turn);
    // How far from the line, to first order: across its slope
    float d = abs(p.x - x0 - high * sin(turn)) / sqrt(1.0 + slope * slope);
    // Past an end, a round cap
    if (y > reach || y < gap)
        d = length(vec2(p.x - x0, y > reach ? y - reach : gap - y));
    float a = clamp(0.5 + (thick - d) * dpr, 0.0, 1.0) * tint.a * qt_Opacity;
    fragColor = vec4(tint.rgb * a, a);
}
