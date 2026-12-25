// Persona 5 Royal: Metaverse Crimson Atmosphere (subtle dramatic red/shadow contrast)
#version 300 es
precision mediump float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 c = texture(tex, v_texcoord);
    float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    vec3 tint = vec3(min(1.0, c.r * 1.12 + 0.03), c.g * 0.88, c.b * 0.90);
    vec3 outc = mix(vec3(luma), tint, 1.15);
    fragColor = vec4(clamp(outc, 0.0, 1.0), c.a);
}
