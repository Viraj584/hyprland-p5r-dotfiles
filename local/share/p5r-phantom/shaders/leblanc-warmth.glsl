// Persona 5 Royal: Late-Night Leblanc Warmth (gentle eye-saving amber/crimson warmth)
#version 300 es
precision mediump float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 c = texture(tex, v_texcoord);
    c.r = min(1.0, c.r * 1.04);
    c.g *= 0.92;
    c.b *= 0.74;
    fragColor = c;
}
