shader_type canvas_item;
render_mode unshaded;
uniform vec4 shade : source_color;
uniform vec4 body : source_color;
uniform vec4 glint : source_color;
uniform vec2 rect_size=vec2(110.0,222.0);
uniform float field_scale=1.0;
uniform float cell_size=16.0;
void fragment(){
    vec2 p=UV*rect_size;
    vec2 edge=min(p,rect_size-p)/field_scale;
    float d=min(edge.x,edge.y);
    bool bright=edge.x<edge.y ? p.x<rect_size.x*0.5 : p.y>rect_size.y*0.5;
    vec3 outer=bright?glint.rgb:shade.rgb;
    vec3 inner=bright?shade.rgb:glint.rgb;
    vec3 c=mix(outer,body.rgb,smoothstep(1.7,2.0,d));
    c=mix(c,inner,smoothstep(5.0,5.3,d));
    if(d<0.35 || abs(d-2.0)<0.12 || abs(d-5.0)<0.12){c*=0.62;}
    if(d>=7.0){
        vec2 cell=mod(p/field_scale-vec2(7.0),vec2(cell_size));
        float dash=step(0.8,cell.x)*step(cell.x,cell_size-0.8);
        c=shade.rgb*0.62*dash*(1.0-smoothstep(0.08,0.25,abs(cell.y-cell_size+0.4)));
    }
    COLOR=vec4(c,1.0);
}
