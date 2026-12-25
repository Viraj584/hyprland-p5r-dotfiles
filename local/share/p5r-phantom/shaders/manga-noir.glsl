// Persona 5 Royal: Manga Noir (stark high-contrast comic monochrome preserving vibrant crimson!)
#version 300 es
precision mediump float;
in vec2 v_texcoord;
uniform sampler2D tex;
out vec4 fragColor;
void main() {
    vec4 c = texture(tex, v_texcoord);
    float luma = dot(c.rgb, vec3(0.299, 0.587, 0.114));
    float redPop = smoothstep(0.18, 0.42, c.r - max(c.g, c.b));
    vec3 mono = vec3(smoothstep(0.04, 0.96, luma));
    vec3 outc = mix(mono, c.rgb * vec3(1.12, 0.92, 0.96), redPop);
    fragColor = vec4(clamp(outc, 0.0, 1.0), c.a);
}
