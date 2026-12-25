shader_type canvas_item;
render_mode unshaded;
uniform sampler2D particle_data : filter_nearest, repeat_disable;
uniform int lane_index = 0;
uniform bool warmup = false;
uniform float burst_age = -1.0;
uniform float burst_extent = 35.0;
uniform vec4 burst_color : source_color = vec4(1.0, 0.8, 0.38, 1.0);
varying vec4 spark_rgba;
varying vec2 disk_coord;
varying float is_disk;

vec2 trajectory(vec2 dir, float radius, float age, float gravity) {
    float progress=(1.0-exp(-2.9*age))/(1.0-exp(-2.9));
    return dir*radius*progress+vec2(0.0,gravity*age*age);
}

void vertex() {
    int i=int(UV.x+0.5);
    int code=int(UV.y+0.5);
    int shape=code/4;
    int corner=code-shape*4;
    vec4 a=texelFetch(particle_data,ivec2(i,lane_index*3),0);
    vec4 b=texelFetch(particle_data,ivec2(i,lane_index*3+1),0);
    vec4 c=texelFetch(particle_data,ivec2(i,lane_index*3+2),0);
    float age=burst_age;
    float life=a.w;
    spark_rgba=vec4(0.0);
    disk_coord=vec2(0.0);
    is_disk=0.0;
    if (age<0.0 || age>=life) {
        VERTEX=vec2(0.0);
    } else {
        float fade=pow(1.0-age/life,0.66);
        float glitter=0.75+0.25*sin(b.w+age*58.0);
        float radius=burst_extent*a.z;
        vec3 tint=mix(burst_color.rgb,vec3(1.0,0.960784,0.831373),b.z);
        if (i>=72) { tint=mix(vec3(1.0,0.945098,0.729412),burst_color.rgb,0.35); }
        if (shape<3) {
            float prior=float(shape)/3.0;
            float next=float(shape+1)/3.0;
            float trail_age=min(age,b.y*(0.84+age*0.7));
            vec2 p0=trajectory(a.xy,radius,max(0.0,age-trail_age*(1.0-prior)),b.x);
            vec2 p1=trajectory(a.xy,radius,max(0.0,age-trail_age*(1.0-next)),b.x);
            vec2 d=p1-p0;
            float len=length(d);
            if (len>0.04) {
                vec2 n=vec2(d.y,-d.x)/len;
                bool end=corner>=2;
                float u=end?next:prior;
                float side=(corner==1 || corner==2)?1.0:-1.0;
                VERTEX=(end?p1:p0)+n*side*(0.045+u*0.13);
                spark_rgba=vec4(tint,u*u*fade*0.96*glitter);
            } else { VERTEX=p0; }
        } else {
            vec2 q=vec2((corner==1 || corner==2)?1.0:-1.0,corner>=2?1.0:-1.0)*1.45;
            is_disk=1.0;
            disk_coord=q;
            if (shape==3) {
                VERTEX=trajectory(a.xy,radius,age,b.x)+q*(0.17+0.10*fade);
                spark_rgba=vec4(mix(tint,vec3(1.0),0.25),min(1.0,fade*glitter*1.45));
            } else if (age>0.13) {
                VERTEX=trajectory(a.xy,radius,max(0.0,age-0.10),b.x)+vec2(c.x,1.2+age*2.4)+q*0.22;
                spark_rgba=vec4(1.0,0.87451,0.686275,fade*0.55*glitter);
            } else { VERTEX=vec2(0.0); }
        }
    }
}

void fragment() {
    float alpha=spark_rgba.a;
    if (is_disk>0.5) {
        float d=length(disk_coord);
        float aa=clamp(fwidth(d)*0.5,0.07,0.45);
        alpha*=1.0-smoothstep(1.0-aa,1.0+aa,d);
    }
    COLOR=vec4(spark_rgba.rgb,warmup?0.0:alpha);
}
