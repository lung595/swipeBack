#version 440

// The light of SwipeBubble.qml: a glow along the left edge, brightest by the orb, the orb's
// halo and core, a ring that leaves it, and a brightness that runs out along the edge.
// Built with: qsb-qt6 --qt6 -o glow.frag.qsb glow.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    // The item's size and the orb's middle, in px
    vec2 res;
    vec2 orb;
    // The edge's glow: how bright, how far in, the lit stretch's half-height, and how
    // bright the rest of the edge is beside it (0 to 1)
    float edge;
    float depth;
    float reach;
    float whole;
    // The lit stretch's middle along the edge, px
    float litAt;
    // The orb: its core's radius, its halo's radius and brightness
    float core;
    float halo;
    float haloLit;
    // The ring: radius and brightness; the run along the edge: place and brightness
    float ring;
    float ringLit;
    float run;
    float runLit;
    float dpr;
    // The lines' thickness (1 as designed), the orb's rim in px, how opaque the fills are,
    // and how light the tint is (0 to 1)
    float line;
    float rim;
    float fill;
    float pale;
    // The light's colour where it thins, by the orb, and the orb's own
    vec4 tint;
    vec4 hot;
};

void main() {
    vec2 p = qt_TexCoord0 * res;
    float y = p.y - litAt;
    float along = whole + (1.0 - whole) * exp(-(y * y) / (reach * reach));
    float front = (abs(y) - run) / 70.0;
    float e = (edge * along + runLit * exp(-front * front)) * exp(-p.x / depth);
    float r = length(p - orb);
    float h = haloLit * exp(-(r * r) / (halo * halo));
    float band = (r - ring) / ((5.0 + ring * 0.06) * line);
    float w = ringLit * exp(-band * band);
    float soft = 0.75 / dpr;
    float disc = core > 0.5 ? 1.0 - smoothstep(core - soft, core + soft, r) : 0.0;
    // A thinned orb keeps a bright middle under the arrow and a rim, which hides the
    // blurred region's stepped edge
    float body = mix(max(fill, 0.78), fill, smoothstep(core * 0.3, core * 0.8, r));
    float edged = max(fill, 0.62) * smoothstep(core - rim - soft, core - rim + soft, r);
    float d = disc * max(body, edged);
    float glow = clamp(e + h + w, 0.0, 1.0);
    // A little noise against banding in the long fades
    float grain = (fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 128.0;
    float l = clamp(glow * 0.9 + grain * glow, 0.0, 1.0);
    // A light tint adds to what is behind it, or it is a pale haze over bright things. A dark
    // one can only cover, so it keeps close: its long faint reach would be a veil.
    l = mix(l * l, l, pale) * fill;
    float cover = 1.0 - 0.5 * pale;
    vec3 c = mix(tint.rgb, hot.rgb, glow);
    // Thin light adds, dense light covers: the halo is never brighter than the orb it is around
    fragColor = vec4(mix(c * l, hot.rgb, d), mix(l * mix(cover, 1.0, l), 1.0, d)) * qt_Opacity;
}
