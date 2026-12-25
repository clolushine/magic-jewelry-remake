shader_type canvas_item;
render_mode unshaded;
uniform float phase : hint_range(0.0,1.0);
uniform bool returning;
uniform bool vertical_retry = false;
uniform vec2 gate_extent = vec2(256.0,240.0);

void fragment(){
    vec2 uv = returning ? 1.0-UV : UV;
    float time = phase*2.0;
    vec2 point = (uv-0.5)*gate_extent*(9.0/min(gate_extent.x,gate_extent.y));
    vec2 grid = vec2(point.x+point.y,point.y-point.x);
    vec2 cell = floor(grid);
    vec2 q = fract(grid)-0.5;
    float seed = fract(sin(dot(cell,vec2(13.31,49.72)))*4237.32);
    // Retry: cover from top to bottom, then reveal from bottom to top.
    // The original title/board diagonal diamond wipe remains unchanged.
    float delay = vertical_retry ? 0.62*uv.y+0.09*seed : 0.48*uv.x+0.19*uv.y+0.09*seed;
    float reveal_delay = vertical_retry ? 0.62*(1.0-uv.y)+0.09*seed : delay;
    float size = smoothstep(delay,delay+0.21,time)*(1.0-smoothstep(1.03+reveal_delay,1.24+reveal_delay,time));
    float d = 2.0*max(abs(q.x),abs(q.y));
    float edge = size*1.012-d;
    float mask = smoothstep(-0.008,0.008,edge)*smoothstep(0.0,0.02,size);
    vec3 hue = mix(vec3(0.14,0.28,0.86),vec3(0.96,0.07,0.43),0.5+0.46*sin(uv.x*5.0-uv.y*2.0+seed));
    float facet = abs(q.x)>abs(q.y) ? sign(q.x)*0.27 : sign(q.y)*0.14;
    vec3 color = hue*(0.46+facet+seed*0.21);
    color += hue*0.36*step(d,0.55);
    color += vec3(0.45,0.75,1.0)*0.19*(1.0-smoothstep(0.0,0.09,abs(d-0.55)));
    color = mix(color,vec3(1.0,0.8,0.36),1.0-smoothstep(0.0,0.035,abs(edge)));
    color += vec3(0.94,0.78,0.56)*exp(-24.0*abs(edge))*(1.0-size);
    COLOR = vec4(color,mask);
}