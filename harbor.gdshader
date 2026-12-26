shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform vec4 shade : source_color;
uniform vec4 body : source_color;
uniform vec4 glint : source_color;
uniform vec4 art_shadow : source_color;
uniform vec4 art_mid : source_color;
uniform vec4 art_light : source_color;
uniform vec4 cloud_tint : source_color;
uniform vec2 field_origin = vec2(59.0,16.0);
uniform vec2 field_end = vec2(155.0,224.0);
uniform float cell_size = 16.0;
uniform vec2 view_size = vec2(256.0,240.0);
uniform vec2 world_offset = vec2(0.0);
uniform float world_scale = 1.0;
uniform bool wide_extension = false;
// True only while virtual screen controls are actually displayed.
uniform bool mobile_artwork = false;
uniform vec4 china_portrait_rect = vec4(0.0);
uniform vec4 paris_portrait_rect = vec4(0.0);
uniform sampler2D statue_matte : filter_linear, repeat_disable;
uniform sampler2D nyc_skyline : filter_nearest, repeat_disable;
uniform float field_scale = 1.0;
uniform bool with_board = true;
uniform float original_mix : hint_range(0.0,1.0) = 0.0;
// World themes are strictly presentation: the original BGM selection owns them.
uniform sampler2D cloud_source : filter_linear, repeat_disable;
uniform sampler2D great_wall_scene : filter_linear, repeat_disable;
uniform sampler2D paris_scene : filter_linear, repeat_disable;
uniform sampler2D great_wall_wide : filter_linear, repeat_disable;
uniform sampler2D paris_wide : filter_linear, repeat_disable;
uniform sampler2D china_wide_horizon : filter_nearest, repeat_disable;
uniform sampler2D china_horizon : filter_nearest, repeat_disable;
uniform sampler2D crane_sheet : filter_linear, repeat_disable;
uniform sampler2D walk_sheet : filter_linear, repeat_disable;
uniform sampler2D peck_sheet : filter_linear, repeat_disable;
uniform vec3 landmark_weights = vec3(1.0,0.0,0.0);
uniform float animal_seconds = 0.0;


// Grade painted ink by its existing material/color information, not a
// full-screen tint. Dark recesses stay black, lit details retain contrast.
// The cool/neutral fill and warmer accents work together as a night scene.
vec3 harbor(vec3 col, int theme, float near) {
    float v=max(col.r,max(col.g,col.b));
    float blue=col.b/max(v,0.002);
    float green=col.g/max(v,0.002);
    float lum=dot(col,vec3(0.2126,0.7152,0.0722));
    float lit=smoothstep(0.20,0.79,green);
    float ink=smoothstep(0.08,0.76,max(blue,green*0.85));
    vec3 mid=art_mid.rgb;
    vec3 warm=art_light.rgb;
    // Different materials: patinated metal in New York, sandstone/brick in
    // China, warm iron and stone in Paris; all share the selected stage mood.
    if(theme==0) {
        mid=mix(mid,vec3(0.79,0.88,0.85),near*0.34);
        warm=mix(warm,vec3(0.93,0.95,0.89),near*0.26);
    } else if(theme==1) {
        mid=mix(mid,vec3(0.85,0.64,0.52),near*0.22);
        warm=mix(warm,vec3(0.96,0.78,0.54),near*0.24);
    } else {
        mid=mix(mid,vec3(0.87,0.74,0.62),near*0.24);
        warm=mix(warm,vec3(0.99,0.81,0.56),near*0.26);
    }
    vec3 mapped=mix(art_shadow.rgb,mid,ink);
    mapped=mix(mapped,warm,lit);
    float intensity=pow(v,0.76)*(0.93+0.07*smoothstep(0.10,0.82,lum));
    // Lower contrast and saturation on distant scenery; keep the near
    // landmark legible without making the entire world one saturated hue.
    float distance_gain=mix(0.90,1.0,near);
    return mix(mapped*intensity*distance_gain,col*distance_gain,original_mix*0.09);
}
vec3 grade_cloud(vec3 col) {
    float v=max(col.r,max(col.g,col.b));
    vec3 ink=mix(art_shadow.rgb,cloud_tint.rgb,smoothstep(0.07,0.85,v));
    return ink*pow(v,0.84)*0.98;
}


float hash21(vec2 v) {
    vec3 q = fract(vec3(v.xyx)*vec3(0.1031,0.1030,0.0973));
    q += dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}

float noise2(vec2 v) {
    vec2 f = fract(v);
    f = f*f*(3.0-2.0*f);
    vec2 i = floor(v);
    return mix(mix(hash21(i), hash21(i+vec2(1,0)), f.x),
               mix(hash21(i+vec2(0,1)), hash21(i+vec2(1,1)), f.x), f.y);
}

vec3 starlight(vec2 p,float t) {
    vec2 tile = floor(p/11.0);
    float id = hash21(tile);
    vec2 center = tile*11.0+2.0+7.0*vec2(hash21(tile+82.0),hash21(tile+17.0));
    vec2 d = abs(p-center);
    float phase = t*(1.5+id*2.3)+id*99.0;
    float glimmer = 0.5+0.5*sin(phase+sin(phase*0.71));
    float pulse = pow(glimmer,5.0);
    float r = 0.26+id*0.22+0.16*pulse;
    float core = 1.0-smoothstep(0.0,r,length(d));
    float ray = length(d)+6.0*min(d.x,d.y);
    float crosslight = 1.0-smoothstep(0.0,1.85,ray);
    float glow = exp(-2.8*dot(d,d));
    vec3 tint = mix(vec3(1.0,0.8,0.36),vec3(0.64,0.85,1.0),step(0.58,id));
    return tint*(core*(0.16+0.79*glimmer)+pulse*(crosslight+0.22*glow))*smoothstep(0.05,0.38,id);
}

// Coordinates relative to the bowl. Upward advection breaks the tips free.
vec3 fire(vec2 p, float t, vec3 under) {
    // Follow the painted lip in native texels: left (820,352), crest
    // (857,340), right (886,344). Preserve the scalloped metal foreground.
    vec2 texel = p * vec2(1295.0/256.0,1215.0/240.0);
    float across = clamp(texel.x-857.0,-37.0,29.0);
    float rim = 340.0 + across*across*(across<0.0 ? 0.00875 : 0.00476);
    float clearance = (rim-texel.y)*(240.0/1215.0);
    float free_tip = smoothstep(0.5,5.0,clearance);
    float h = mix(clearance,68.5-p.y,free_tip);
    float x = p.x-168.7;
    float gust = noise2(vec2(t*1.7,12.7));
    float u = max(0.0,h)/19.0;
    float drift = u*(4.0+3.6*sin(t*2.3-u*3.0)+2.6*gust);
    vec2 flow = vec2(x-drift,h-20.0*t);
    float waves = noise2(flow*vec2(0.31,0.13));
    float eddy = noise2(flow*vec2(0.64,0.26)+vec2(12.0,t*1.4));
    float detail = noise2(flow*vec2(1.2,0.46));
    float dx = x-drift+free_tip*(waves-0.5)*(2.1+4.5*u);
    float fuel = -4.0;
    for(int i=0; i<5; i++){
        float j = float(i)-2.0;
        float lift = 19.5-abs(j)*4.1+3.7*sin(j*7.6+t*(4.1+0.39*j))+3.5*(gust-0.5);
        float lane = dx-j*2.72-1.45*sin(h*0.47-t*5.4+j*2.1)*smoothstep(0.0,8.0,h);
        fuel = max(fuel,1.0-h/lift-abs(lane)/(3.7+0.6*gust));
    }
    float turbulence = 0.55*(waves-0.5)+0.43*(eddy-0.5)+0.22*(detail-0.5);
    fuel += turbulence*smoothstep(0.0,4.0,h);
    float opening = 1.0-smoothstep(6.5,7.6,abs(x-0.18));
    float base = mix(opening,1.0,free_tip);
    float blend = smoothstep(0.55,2.65,clearance);
    vec3 lip = under;
    float old_flame = step(157.0,p.x)*step(p.x,183.0)*step(49.0,p.y);
    under *= 1.0-blend*old_flame;
    vec3 heat = mix(vec3(0.96,0.075,0.006),vec3(1.0,0.49,0.01),smoothstep(0.04,0.32,fuel));
    heat = mix(heat,vec3(1.0,0.91,0.055),smoothstep(0.27,0.55,fuel));
    heat = mix(heat,vec3(1.0,1.0,0.72),smoothstep(0.56,0.90,fuel));
    float halo = exp(-0.009*(x*x+0.56*(h-6.0)*(h-6.0)));
    vec3 col = under+vec3(0.29,0.075,0.005)*halo*(0.65+0.6*gust);
    col = mix(col,heat,base*smoothstep(0.012,0.105,fuel));
    for(int i=0;i<22;i++){
        float n = float(i);
        float cycle = t*(0.47+0.49*hash21(vec2(n,9.0)))+n*0.618;
        float age = fract(cycle);
        vec2 id = vec2(n,floor(cycle));
        float seed = hash21(id);
        float rise = 6.0+(20.0+25.0*seed)*age*(1.35-0.35*age);
        float bend = age*(4.0+11.0*hash21(id+7.0));
        float sx = 10.0*(hash21(id+23.0)-0.42)+bend+age*3.2*sin(8.0*age+seed*27.0);
        vec2 d = vec2(x-sx,h-rise);
        d.x -= d.y*(0.25+0.47*cos(8.0*age+seed*27.0));
        float radius = (0.22+0.42*seed)*(1.0-0.59*age);
        float spark = 1.0-smoothstep(0.0,radius,length(d*vec2(1.0,0.47)));
        float light = (spark+0.20*exp(-1.9*dot(d,d)))*(1.0-smoothstep(0.56,1.0,age));
        col += mix(vec3(1.0,0.88,0.24),vec3(1.0,0.17,0.01),age)*light;
    }
    return mix(lip,col,blend);
}

// Foreshorten each impact along the radial axis of the lunar disc.
float crater(vec2 moon, vec2 center, float radius) {
    vec2 v = (moon-center)/radius;
    vec2 axis = normalize(center);
    float z = sqrt(max(0.18,1.0-dot(center,center)/93.0));
    v += axis * dot(v,axis) * (1.0/z-1.0);
    float r = length(v);
    float facing = dot(v,vec2(0.76,0.65));
    float bowl = 1.0-smoothstep(0.55,1.0,r);
    float lip = 1.0-smoothstep(0.04,0.29,abs(r-1.0));
    return lip*(0.09+0.12*facing)-bowl*(0.19+0.29*facing);
}

// Cover the black recesses inside the silhouettes as well as their lit edges.
float solid_foreground(vec2 p) {
    float y = p.y;
    float x = p.x;
    if (y >= 210.0) { return 1.0; }
    float statue = texture(statue_matte,p/vec2(256.0,240.0)).r;
    if (statue>0.0) { return statue; }
    if (x < 157.0) {
        if (x < 60.0) {
            float roof = texture(nyc_skyline,vec2(clamp(x/60.0,0.0,1.0),0.5)).r*255.0;
            return step(roof,y);
        }
        if (y>182.0) { return 1.0; }
    } else {
        // A contour matte derived from the actual artwork, not a broad
        // rectangle around the figure. Includes the black interior folds.
        return texture(statue_matte,p/vec2(256.0,240.0)).r;
    }
    return 0.0;
}

// Isolate the orange/red cloud ink from the magenta skyline and statue.
// Sampling only the open central sky prevents moving any foreground geometry.
vec3 lower_cloud_ink(vec3 color) {
    float red = max(color.r,0.003);
    float mask = (1.0-smoothstep(0.14,0.48,color.b/red))*(1.0-smoothstep(0.72,0.96,color.g/red));
    return color*mask;
}


// Use the original isolated cloud ink on every landmark, never bake the
// moon or cloud layer into the Great Wall or Paris plates.
vec3 world_cloud_sample(vec2 p) {
    vec2 uv = p/vec2(256.0,240.0);
    vec3 col = lower_cloud_ink(texture(cloud_source,uv).rgb);
    col *= 1.0-texture(statue_matte,uv).r;
    float old_moon = (1.0-smoothstep(34.0,37.0,p.x))*smoothstep(37.0,40.0,p.y)*(1.0-smoothstep(60.0,63.0,p.y));
    col *= 1.0-old_moon;
    if (p.x<42.0 && p.y>120.0) { col=vec3(0.0); }
    return col;
}
vec3 world_cloud_strip(float x,float y,float start,float width) {
    float phase=mod(x,width);
    vec3 col=world_cloud_sample(vec2(start+phase,y));
    if(phase<10.0) {
        col=mix(world_cloud_sample(vec2(start+width+phase,y)),col,smoothstep(0.0,10.0,phase));
    }
    return col;
}
vec3 world_clouds(vec2 p,vec2 viewport,float t) {
    float x=wide_extension ? viewport.x : p.x;
    float y=p.y+0.56*sin(x*0.099-t*0.68);
    float high=max(smoothstep(16.0,19.0,p.y)*(1.0-smoothstep(33.0,38.0,p.y)),
        smoothstep(58.0,62.0,p.y)*(1.0-smoothstep(134.0,139.0,p.y)));
    float lower=smoothstep(128.0,134.0,p.y)*(1.0-smoothstep(178.0,184.0,p.y));
    vec3 upper=mix(world_cloud_strip(x+16.0-t*2.8,y,0.0,126.0),
        world_cloud_strip(x+73.0-t*4.7,y+0.8,0.0,126.0),smoothstep(76.0,85.0,p.y));
    vec3 low=mix(world_cloud_strip(x-t*2.1-42.0,y,42.0,110.0),
        world_cloud_strip(x+29.0-t*1.35-42.0,y,42.0,110.0),smoothstep(160.0,164.0,p.y));
    return max(upper*high,low*lower);
}
// Reflected samples extend the harbor artwork, never the celestial disk.
// Use the same unreflected center on every panorama and during fades.
vec2 moon_position(vec2 viewport, vec2 local) {
    if (wide_extension) {
        return vec2(viewport.x-13.0,(viewport.y-world_offset.y)/world_scale);
    }
    return local;
}
vec4 landmark_moon(vec2 p) {
    vec2 moon=p-vec2(23.7,50.1);
    float radius=length(moon);
    if(radius>=12.0) { return vec4(0.0); }
    float disk=1.0-smoothstep(9.45,9.80,radius);
    float lit=smoothstep(9.95,10.42,length(moon+vec2(5.7,5.0)));
    float grain=noise2(moon*2.45)*0.085+noise2(moon*0.84)*0.095;
    float maria=noise2(moon*0.35+8.4)*0.32;
    float relief=0.91+grain-0.24*maria-0.10*smoothstep(8.1,9.8,radius);
    relief+=crater(moon,vec2(5.74,2.72),1.12)+crater(moon,vec2(7.58,1.37),0.51);
    relief+=crater(moon,vec2(6.42,-3.3),0.77)+crater(moon,vec2(7.65,-2.22),0.36);
    relief+=crater(moon,vec2(5.38,-0.81),0.46)+crater(moon,vec2(-2.31,6.51),0.56);
    relief+=crater(moon,vec2(3.26,5.04),0.42);
    vec3 ivory=mix(vec3(0.92,0.86,0.73),vec3(1.0,0.985,0.92),smoothstep(10.0,13.0,length(moon+vec2(5.7,5.0))));
    return vec4(ivory*relief*disk*lit,disk);
}
vec4 over_layer(vec4 base,vec4 layer) {
    // Layer is straight-alpha, base is premultiplied.
    return vec4(mix(base.rgb,layer.rgb,layer.a),layer.a+(1.0-layer.a)*base.a);
}
vec4 crane_at(vec2 texel,vec2 perch_origin,float sprite_side,float seconds) {
    vec2 local=(texel-perch_origin)/sprite_side;
    if (any(lessThan(local,vec2(0.0))) || any(greaterThanEqual(local,vec2(1.0)))) { return vec4(0.0); }
    float t=mod(seconds,4.8);
    float slot=0.0;
    if(t>=1.1 && t<1.9) { slot=min(15.0,floor((t-1.1)*20.0)); }
    else if(t>=1.9 && t<2.18) { slot=15.0; }
    else if(t>=2.18 && t<2.98) { slot=max(0.0,15.0-floor((t-2.18)*20.0)); }
    vec2 origin=floor(vec2(mod(slot,4.0),floor(slot/4.0))*1254.0/4.0);
    vec2 uv=(origin+clamp(local*313.0,vec2(0.5),vec2(312.5)))/1254.0;
    return texture(crane_sheet,uv);
}
float pigeon_shift(float t) {
    if(t<2.5) { return 0.0; }
    if(t<4.1) { return (t-2.5)*14.0; }
    if(t<5.6) { return 22.4; }
    if(t<7.2) { return (7.2-t)*14.0; }
    return 0.0;
}
vec4 pigeon_at(vec2 texel,vec2 origin,vec2 display_size,float seconds,float speed_ratio) {
    float t=mod(seconds,8.0);
    origin.x-=pigeon_shift(t)*speed_ratio;
    vec2 local=(texel-origin)/display_size;
    if (any(lessThan(local,vec2(0.0))) || any(greaterThanEqual(local,vec2(1.0)))) { return vec4(0.0); }
    bool walking=(t>=2.5 && t<4.1)||(t>=5.6 && t<7.2);
    bool right=t>=5.6;
    float slot=0.0;
    if(walking) {
        slot=mod(floor((t-(right?5.6:2.5))*20.0),8.0);
    } else {
        float d=-1.0;
        if(t>=0.62 && t<1.42) { d=t-0.62; }
        else if(t>=1.48 && t<2.28) { d=t-1.48; }
        else if(t>=4.36 && t<5.16) { d=t-4.36; }
        if(d>=0.0) {
            slot=d<0.4 ? min(7.0,floor(d*20.0)) : max(0.0,7.0-floor((d-0.4)*20.0));
        }
    }
    // Same foot-alignment as the approved animation preview: all cells use
    // 400x580 transparent placement with the baseline at source y=424.
    local*=vec2(400.0,580.0);
    if(right) { local.x=400.0-local.x; }
    float bottom=399.0;
    if(walking) {
        bottom=slot<4.0 ? (slot==1.0?397.0:396.0) : (slot==5.0||slot==6.0?382.0:381.0);
    } else {
        bottom=slot<4.0?399.0:(slot==7.0?368.0:367.0);
    }
    local.y-=424.0-bottom;
    if(any(lessThan(local,vec2(0.0)))||any(greaterThanEqual(local,vec2(384.0,512.0)))) { return vec4(0.0); }
    vec2 cell=vec2(mod(slot,4.0),floor(slot/4.0))*vec2(384.0,512.0);
    vec2 uv=(cell+clamp(local,vec2(0.5),vec2(383.5,511.5)))/vec2(1536.0,1024.0);
    if(walking) { return texture(walk_sheet,uv); }
    return texture(peck_sheet,uv);
}

// Small, independently moving crowns painted into the existing mountain
// plates. The masks are in native artwork UVs, never screen coordinates.
float crown_patch(vec2 uv, vec2 center, vec2 radius) {
    vec2 d=(uv-center)/radius;
    return 1.0-smoothstep(0.28,1.0,dot(d,d));
}
float china_crown_mask(vec2 uv, bool panorama) {
    float m=0.0;
    if(panorama) {
        m=max(m,crown_patch(uv,vec2(0.074,0.915),vec2(0.082,0.079)));
        m=max(m,crown_patch(uv,vec2(0.26,0.884),vec2(0.090,0.062)));
        m=max(m,crown_patch(uv,vec2(0.55,0.934),vec2(0.107,0.072)));
        m=max(m,crown_patch(uv,vec2(0.65,0.912),vec2(0.058,0.046)));
        m=max(m,crown_patch(uv,vec2(0.735,0.632),vec2(0.034,0.054)));
        m=max(m,crown_patch(uv,vec2(0.757,0.795),vec2(0.028,0.038)));
    } else {
        m=max(m,crown_patch(uv,vec2(0.076,0.936),vec2(0.086,0.066)));
        m=max(m,crown_patch(uv,vec2(0.33,0.916),vec2(0.094,0.061)));
        m=max(m,crown_patch(uv,vec2(0.49,0.944),vec2(0.084,0.058)));
        m=max(m,crown_patch(uv,vec2(0.605,0.655),vec2(0.043,0.046)));
        m=max(m,crown_patch(uv,vec2(0.626,0.827),vec2(0.048,0.042)));
    }
    return m;
}
// Thin, elongated mist currents sit BELOW the far wall and behind the
// near tower. Two routes drift at different rates; the soft bands never
// enter the open sky or the foreground stonework.
float china_valley_mist(vec2 uv, bool panorama, float seconds) {
    float x=uv.x;
    float y=uv.y;
    float route=panorama?0.824:0.871;
    float reach=panorama?0.795:0.66;
    float safe=1.0-smoothstep(reach-0.12,reach,x);
    if(safe<=0.0 || y<route-0.11 || y>0.985) { return 0.0; }
    float wind=0.43*sin(seconds*0.05235988);
    float flow=0.36*sin(seconds*0.07853982+1.2);
    float a=noise2(vec2((x-wind)*9.0,y*8.0+1.8));
    float b=noise2(vec2((x+flow)*14.0,y*14.0+31.0));
    float contour=route+0.018*sin(x*18.0+0.3)+0.023*(a-0.5);
    float lane=1.0-smoothstep(0.006,0.035,abs(y-contour));
    float lower=1.0-smoothstep(0.003,0.027,abs(y-contour-0.054-0.018*(b-0.5)));
    float strands=smoothstep(0.23,0.78,a*0.56+b*0.44);
    return safe*(0.52*lane*strands+0.32*lower*smoothstep(0.23,0.78,b));
}

vec4 render_landmark(int theme,vec2 p,vec2 world_screen,vec2 viewport,float t) {
    // Match the original world transform without the statue-only rotation.
    // Equal scaling in source pixels, a tiny horizontal crop for Paris.
    // A real, separately painted 1672 x 941 panorama is used on wide
    // displays. Source coordinates never follow the old mirror extension.
    bool panorama=wide_extension && view_size.x>=300.0;
    vec2 pixels=panorama?vec2(1672.0,941.0):(theme==1?vec2(1295.0,1215.0):vec2(1312.0,1199.0));
    float width=pixels.x/pixels.y*240.0;
    // Portrait has touch controls at the bottom. Raise the artwork (not
    // the shared sky) so the marked animals stay in the visible right lane.
    bool tall=view_size.y>300.0 && !wide_extension;
    bool china_portrait=theme==1 && tall && china_portrait_rect.z>0.0;
    bool paris_portrait=theme==2 && tall && paris_portrait_rect.z>0.0;
    float art_y=world_screen.y+(tall && !china_portrait && !paris_portrait?min(76.0,view_size.y*0.15)/max(world_scale,0.1):0.0);
    if(panorama) {
        // Uniform fit by width, bottom aligned; taller/narrower wide screens
        // reveal extra sky rather than stretch or copy the panorama.
        float art_height=240.0*view_size.x/width;
        art_y=(viewport.y-(view_size.y-art_height))/art_height*240.0;
    }
    if(china_portrait) {
        art_y=(viewport.y-china_portrait_rect.y)/china_portrait_rect.w*240.0;
    }
    if(paris_portrait) {
        art_y=(viewport.y-paris_portrait_rect.y)/paris_portrait_rect.w*240.0;
    }
    float tail=(china_portrait || paris_portrait)?0.0:max(0.0,art_y-239.8);
    float sample_y=clamp(art_y,0.0,239.8);
    if(tall && tail>0.0) {
        // A native-scale reflected ground/water continuation underneath the
        // controls instead of distorting the artwork or leaving black bars.
        float phase=mod(tail,54.0);
        sample_y=239.8-min(phase,54.0-phase);
    }
    float art_x=panorama?viewport.x/view_size.x:(p.x-128.0)/width+0.5;
    if(china_portrait) { art_x=(viewport.x-china_portrait_rect.x)/china_portrait_rect.z; }
    if(paris_portrait) { art_x=(viewport.x-paris_portrait_rect.x)/paris_portrait_rect.z; }
    vec2 uv=vec2(art_x,sample_y/240.0);
    vec2 texel=uv*pixels;
    vec3 raw;
    float solid;
    if(theme==1) {
        raw=panorama?texture(great_wall_wide,uv).rgb:texture(great_wall_scene,uv).rgb;
        if(uv.y>0.53 && art_y>=0.0 && art_y<=239.8) {
            float wind_mask=china_crown_mask(uv,panorama);
            if(wind_mask>0.005) {
                // Restrict the moving ink to foliage, not orange stone or
                // the mountain silhouette; keep the source edges fixed.
                float foliage=smoothstep(0.09,0.32,raw.r)*smoothstep(0.09,0.42,raw.b/max(raw.r,0.001));
                foliage*=1.0-smoothstep(0.32,0.60,raw.g/max(raw.r,0.001));
                float phase=uv.x*47.0+uv.y*26.0;
                float gust=sin(animal_seconds*1.30899694+phase);
                float flutter=sin(animal_seconds*2.61799388+phase*1.91);
                vec2 sway=vec2(4.2*gust+1.1*flutter,1.5*sin(animal_seconds*1.74532925+phase*1.3))/pixels;
                vec2 moving_uv=uv+sway*wind_mask;
                vec3 moving=panorama?texture(great_wall_wide,moving_uv).rgb:texture(great_wall_scene,moving_uv).rgb;
                raw=mix(raw,moving,foliage*wind_mask*0.90);
            }
        }
        vec2 encoded=panorama?texture(china_wide_horizon,vec2(uv.x,0.5)).rg:texture(china_horizon,vec2(uv.x,0.5)).rg;
        float skyline=(round(encoded.r*255.0)*256.0+round(encoded.g*255.0))/65535.0;
        solid=smoothstep(skyline,skyline+1.5/pixels.y,uv.y);
    } else {
        vec2 water_uv=uv;
        float water=panorama?smoothstep(0.854,0.870,uv.y):smoothstep(0.883,0.901,uv.y);
        float water_depth=0.0;
        if(paris_portrait) {
            // Only the painted river is extended below the promenade.
            // Monotonic remapping uses each water row once, not reflected
            // scenery. Fine wave modulation breaks up long reflections.
            float water_top=paris_portrait_rect.y+0.902*paris_portrait_rect.w;
            water=smoothstep(0.895,0.902,uv.y);
            water_depth=clamp((viewport.y-water_top)/max(1.0,view_size.y-water_top),0.0,1.0);
            if(viewport.y>=water_top) {
                water_uv.y=mix(0.902,0.999,water_depth);
                water_uv.y+=0.0013*sin(viewport.y*3.3+p.x*0.12+t*2.0)*smoothstep(0.0,0.05,water_depth);
                water=1.0;
            }
        }
        water_uv.x+=water*(1.2*sin(p.y*2.6+t*2.4+p.x*0.19)+0.55*cos(p.y*4.6-t*3.1))/width;
        water_uv.y+=water*0.25*sin(t*2.3+p.x*0.42+p.y)/240.0;
        raw=panorama?texture(paris_wide,water_uv).rgb:texture(paris_scene,water_uv).rgb;
        if(paris_portrait) {
            float ripple=0.88+0.12*sin(viewport.y*4.1+0.6*sin(p.x*0.2+t*1.7));
            raw*=mix(1.0,ripple*(1.0-0.28*water_depth),smoothstep(0.02,0.16,water_depth));
        }
        // Leave real openings in the lattice and arches transparent to sky.
        solid=panorama?smoothstep(0.824,0.840,uv.y):smoothstep(0.866,0.875,uv.y);
    }
    if(tall && tail>0.0) {
        raw*=1.0-0.52*smoothstep(0.0,80.0,tail);
        solid=1.0;
    }
    if(art_y<0.0) { raw=vec3(0.0); solid=0.0; }
    float brightness=max(raw.r,max(raw.g,raw.b));
    float art_a=max(solid,smoothstep(0.006,0.075,brightness));
    vec3 clouds=world_clouds(p,viewport,t);
    vec3 air=grade_cloud(clouds);
    // Identical old left-screen moon transform: one shared crescent even
    // halfway through a scene fade, rather than a second ghost moon.
    vec2 moon_p=p;
    float moon_area=1.0-smoothstep(60.0,65.0,p.y);
    moon_p.x-=13.0*moon_area*smoothstep(0.0,24.0,p.x)*(1.0-smoothstep(48.0,69.0,p.x));
    moon_p=moon_position(viewport,moon_p);
    if(p.y<100.0 && length(moon_p-vec2(23.7,50.1))>11.0) {
        air+=starlight(wide_extension?viewport:moon_p,t)*(1.0-smoothstep(0.03,0.4,length(clouds)));
    }
    float air_a=clamp(max(air.r,max(air.g,air.b)),0.0,1.0);
    vec4 moon=landmark_moon(moon_p);
    air=mix(air,moon.rgb,moon.a);
    air_a=moon.a+(1.0-moon.a)*air_a;
    if(world_screen.y<0.0) {
        float fade=smoothstep(-12.0,0.0,world_screen.y);
        air=mix(vec3(0.009,0.014,0.031)+starlight(world_screen,t),air,fade);
        // The black backing already exists behind the meteors. Keep the
        // extended sky transparent to them; solid landmark art stays opaque.
        air_a=mix(clamp(max(air.r,max(air.g,air.b)),0.0,1.0),air_a,fade);
    }
    float near=smoothstep(0.43,0.78,uv.x)*smoothstep(0.32,0.65,uv.y);
    vec3 art=harbor(raw,theme,near);
    if(theme==1 && art_y>=0.0 && art_y<=239.8) {
        // Stage-coordinated silver night mist; bright masonry remains
        // untouched and animals are composited later, in front of it.
        float mist=china_valley_mist(uv,panorama,animal_seconds)*solid;
        float stone=smoothstep(0.28,0.65,raw.g/max(raw.r,0.001))*smoothstep(0.16,0.55,brightness);
        vec3 haze=mix(art_mid.rgb,vec3(0.76,0.81,0.87),0.52)*0.73;
        art=mix(art,haze,mist*(1.0-stone)*(1.0-0.32*smoothstep(0.28,0.83,brightness)));
    }
    vec4 color=vec4(art+air*(1.0-art_a),art_a+(1.0-art_a)*air_a);
    // All animal coordinates stay in the same native source coordinate space
    // as their perch/ground, across portrait, windowed and widescreen.
    if(art_y>=0.0 && art_y<=239.8) {
        if(theme==1) {
            // Each authored plate has its own measured perch, both use the
            // very same 16-frame bird; no palette treatment of the animal.
            if(panorama) {
                // Mobile crane stands on the high front crenellation,
                // away from the lower right virtual-pad group.
                vec2 perch=mobile_artwork?vec2(1456.0,316.0):vec2(1290.0,661.0);
                color=over_layer(color,crane_at(texel,perch,mobile_artwork?90.0:118.0,animal_seconds));
            } else {
                bool avoid_controls=china_portrait && mobile_artwork;
                vec2 perch=avoid_controls?vec2(1058.0,456.0):vec2(853.0,895.0);
                color=over_layer(color,crane_at(texel,perch,avoid_controls?112.0:152.0,animal_seconds));
            }
        } else {
            if(panorama) {
                if(mobile_artwork) {
                    // Farther promenade, left of the default right-pad group:
                    // keep the original walk/peck gait, with smaller sprites.
                    color=over_layer(color,pigeon_at(texel,vec2(1140.0,746.0),vec2(32.0,46.0),animal_seconds,0.70));
                    color=over_layer(color,pigeon_at(texel,vec2(1207.0,750.0),vec2(28.0,41.0),animal_seconds+1.4,0.63));
                } else {
                    color=over_layer(color,pigeon_at(texel,vec2(1433.0,738.0),vec2(36.0,52.0),animal_seconds,0.785));
                    color=over_layer(color,pigeon_at(texel,vec2(1499.0,742.0),vec2(31.0,45.0),animal_seconds+1.4,0.729));
                }
            } else {
                if(paris_portrait && mobile_artwork) {
                    color=over_layer(color,pigeon_at(texel,vec2(978.0,997.0),vec2(40.0,58.0),animal_seconds,0.87));
                    color=over_layer(color,pigeon_at(texel,vec2(1034.0,1002.0),vec2(35.0,51.0),animal_seconds+1.4,0.81));
                } else {
                    color=over_layer(color,pigeon_at(texel,vec2(1073.0,994.0),vec2(46.0,67.0),animal_seconds,1.0));
                    color=over_layer(color,pigeon_at(texel,vec2(1147.0,1004.0),vec2(40.0,58.0),animal_seconds+1.4,0.92857));
                }
            }
        }
    }
    if(!tall && world_screen.y>239.8) {
        float fade=smoothstep(239.8,299.0,world_screen.y);
        color=mix(color,vec4(0.009,0.014,0.031,1.0),fade);
    }
    return color;
}

// Restore crisp masonry/window edges after the scene's fractional upscale.
// The source is the existing authored harbor plate; only magenta urban ink
// (not red clouds, water, moon or Liberty) participates in this small kernel.
vec3 nyc_crisp_city(vec2 uv, vec3 center) {
    vec2 texel=1.0/vec2(textureSize(cloud_source,0));
    vec3 nearby=(texture(cloud_source,uv+vec2(texel.x,0.0)).rgb+
                 texture(cloud_source,uv-vec2(texel.x,0.0)).rgb+
                 texture(cloud_source,uv+vec2(0.0,texel.y)).rgb+
                 texture(cloud_source,uv-vec2(0.0,texel.y)).rgb)*0.25;
    vec3 ink=max(center,nearby);
    float magenta=smoothstep(0.20,0.46,ink.b/max(ink.r,0.002))*smoothstep(0.035,0.17,ink.r);
    vec3 detail=clamp(center+(center-nearby)*1.25,vec3(0.0),vec3(1.0));
    return mix(center,detail,magenta);
}

// Lit panes are light pink/ivory in the reference plate, while the outline is
// saturated magenta. Animate panes independently; never dim entire buildings.
float nyc_window_ink(vec3 rgb) {
    float red=max(rgb.r,0.002);
    return smoothstep(0.27,0.53,rgb.r)*smoothstep(0.13,0.35,rgb.g/red)*
           smoothstep(0.40,0.66,rgb.b/red);
}

void fragment(){
    vec2 viewport = UV*view_size;
    // The board is completely opaque; don't evaluate fire, clouds, stars,
    // panorama sampling or animal animation for pixels underneath it.
    vec2 edge=min(viewport-field_origin,field_end-viewport)/field_scale+vec2(7.0);
    float d=min(edge.x,edge.y);
    if(with_board && d>=0.0){
        bool bright=edge.x<edge.y ? viewport.x<(field_origin.x+field_end.x)*0.5 : viewport.y>(field_origin.y+field_end.y)*0.5;
        vec3 outer=bright?glint.rgb:shade.rgb;
        vec3 inner=bright?shade.rgb:glint.rgb;
        vec3 c=mix(outer,body.rgb,smoothstep(1.7,2.0,d));
        c=mix(c,inner,smoothstep(5.0,5.3,d));
        if(d<0.35 || abs(d-2.0)<0.12 || abs(d-5.0)<0.12){c*=0.62;}
        if(d>=7.0){
            vec2 cell=mod((viewport-field_origin)/field_scale,vec2(cell_size));
            float dash=step(0.8,cell.x)*step(cell.x,cell_size-0.8);
            c=shade.rgb*0.62*dash*(1.0-smoothstep(0.08,0.25,abs(cell.y-cell_size+0.4)));
        }
        COLOR=vec4(c,1.0);
    } else {

    vec2 world_screen = (viewport-world_offset)/world_scale;
    // Keep both visible harbor halves at native scale. Their overlap is
    // hidden behind the board, not stretched. Only unusually wide displays
    // require a reflected continuation of the empty central harbor.
    if (wide_extension) {
        float extra = max(0.0,view_size.x-256.0);
        float join_x = (field_origin.x+field_end.x)*0.5;
        float x = viewport.x;
        if (x <= join_x) {
            float phase = mod(max(0.0,x-147.0),154.0);
            world_screen.x = x <= 147.0 ? x : 147.0-min(phase,154.0-phase);
        } else {
            float original_x = x-extra;
            float phase = mod(max(0.0,40.0-original_x),150.0);
            world_screen.x = original_x >= 40.0 ? original_x : 40.0+min(phase,150.0-phase);
        }
    }
    vec2 screen = vec2(abs(world_screen.x),clamp(world_screen.y,0.0,239.8));
    float t=TIME;
    vec4 themed=vec4(0.0);
    if(landmark_weights.x>0.00001) {
    // Inverse portrait transform. All torch, plume and occlusion math uses
    // this same space. The field and HUD remain screen aligned.
    vec2 p = screen;
    vec2 rel = screen - vec2(179.0,70.0);
    float angle = 0.103;
    mat2 turn = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
    vec2 portrait = vec2(169.0,68.0)+(turn*rel)/vec2(0.875,1.06);
    float transformed = smoothstep(78.0,171.0,screen.x);
    p = mix(screen,portrait,transformed);
    float moon_area = 1.0-smoothstep(60.0,65.0,screen.y);
    p.x -= 13.0*moon_area*smoothstep(0.0,24.0,screen.x)*(1.0-smoothstep(48.0,69.0,screen.x));
    vec2 q = p;
    float water = smoothstep(211.0,216.0,p.y)*(1.0-smoothstep(143.0,155.0,p.x));
    q.x += water*(1.35*sin(p.y*2.6+t*2.4+p.x*0.19)+0.65*cos(p.y*4.6-t*3.1));
    q.y += water*0.32*sin(t*2.3+p.x*0.42+p.y);
    vec3 raw = texture(TEXTURE,q/vec2(256.0,240.0)).rgb;
    float urban=0.0;
    vec2 pane_coord=q;
    // City source UVs are stable in world space; the statue and water are excluded.
    if(p.x<166.0 && p.y>110.0 && p.y<211.0 && solid_foreground(p)>0.5) {
        urban=1.0-texture(statue_matte,p/vec2(256.0,240.0)).r;
        if(urban>0.0) {
            raw=mix(raw,nyc_crisp_city(q/vec2(256.0,240.0),raw),urban);
        }
    }
    // Sample a level horizon independently of the angled robe silhouette.
    if(screen.y>174.0 && screen.x>85.0 && p.x<174.0) {
        float seam = 169.5 - 0.055*max(0.0,p.y-183.0) - 0.72*max(0.0,p.y-213.0);
        float coast = smoothstep(174.0,187.0,screen.y)*(1.0-smoothstep(seam-3.0,seam,p.x));
        vec2 city_uv = vec2(mix(screen.x,screen.x*0.82,smoothstep(85.0,162.0,screen.x)),screen.y);
        city_uv.x += (q.x-p.x);
        vec3 flat_city = texture(TEXTURE,city_uv/vec2(256.0,240.0)).rgb;
        if(screen.y<211.0 && coast>0.0) {
            flat_city=nyc_crisp_city(city_uv/vec2(256.0,240.0),flat_city);
            urban=max(urban,coast);
            pane_coord=mix(pane_coord,city_uv,coast);
        }
        raw = mix(raw,flat_city,coast);
    }
    // Read window paint before animated sky/clouds are mixed in.
    float window_mask=nyc_window_ink(raw)*urban;
    // Animate the isolated high clouds too. The main band covers the
    // entire middle sky up to the overlap with the low cloud banks.
    float high_cloud_band = smoothstep(16.0,19.0,p.y)*(1.0-smoothstep(33.0,38.0,p.y));
    float main_cloud_band = smoothstep(58.0,62.0,p.y)*(1.0-smoothstep(134.0,139.0,p.y));
    float sky = max(high_cloud_band,main_cloud_band);
    float open = 1.0-solid_foreground(p);
    float cloud_density = length(raw);
    if (sky*open>0.0) {
        float high = smoothstep(76.0,85.0,p.y);
        float cloud_x = wide_extension ? viewport.x : p.x;
        float x = mod(cloud_x+16.0-t*2.8,126.0);
        float y = p.y + 0.56*sin(0.099*cloud_x-t*0.68);
        vec2 size = vec2(256.0,240.0);
        vec3 a = lower_cloud_ink(texture(TEXTURE,vec2(x,y)/size).rgb);
        a *= 1.0-(1.0-smoothstep(34.0,37.0,x))*smoothstep(37.0,40.0,y)*(1.0-smoothstep(60.0,63.0,y));
        vec3 b = lower_cloud_ink(texture(TEXTURE,vec2(x+126.0,y)/size).rgb)*(1.0-texture(statue_matte,vec2(x+126.0,y)/size).r);
        vec3 upper = mix(b,a,smoothstep(0.0,16.0,x));
        x = mod(cloud_x+73.0-t*4.7,126.0);
        a = lower_cloud_ink(texture(TEXTURE,vec2(x,y+0.8)/size).rgb);
        a *= 1.0-(1.0-smoothstep(34.0,37.0,x))*smoothstep(37.0,40.0,y+0.8)*(1.0-smoothstep(60.0,63.0,y+0.8));
        b = lower_cloud_ink(texture(TEXTURE,vec2(x+126.0,y+0.8)/size).rgb)*(1.0-texture(statue_matte,vec2(x+126.0,y+0.8)/size).r);
        vec3 drifted = mix(upper,mix(b,a,smoothstep(0.0,16.0,x)),high);
        // Remove cloud ink only. The original antenna, moon and building colors stay in place.
        vec3 fixed_upper = max(raw-lower_cloud_ink(raw),vec3(0.0));
        raw = mix(raw,max(fixed_upper,drifted),sky*open);
        cloud_density = length(raw);
    }
    // Mid/lower cloud banks move at independent slow rates. Preserve the
    // foreground silhouettes and clear the static cloud pixels first.
    float lower_band = smoothstep(128.0,134.0,p.y)*(1.0-smoothstep(178.0,184.0,p.y));
    float lower_open = smoothstep(0.0,2.0,p.x);
    float lower_mix = lower_band*lower_open*(1.0-solid_foreground(p));
    if (lower_mix>0.0) {
        float drift_x = wide_extension ? viewport.x : p.x;
        float drift_y = p.y+0.30*sin(0.075*drift_x-t*0.35);
        // Inline builtin TEXTURE sampling for the exported Compatibility shader compiler.
        vec2 dimensions = vec2(256.0,240.0);
        float middle_phase = mod(drift_x-t*2.1-42.0,110.0);
        float low_phase = mod(drift_x+29.0-t*1.35-42.0,110.0);
        vec3 middle_cloud = lower_cloud_ink(texture(TEXTURE,vec2(42.0+middle_phase,drift_y)/dimensions).rgb);
        vec3 low_cloud = lower_cloud_ink(texture(TEXTURE,vec2(42.0+low_phase,drift_y)/dimensions).rgb);
        if (middle_phase<10.0) {
            vec3 overlap = lower_cloud_ink(texture(TEXTURE,vec2(152.0+middle_phase,drift_y)/dimensions).rgb);
            middle_cloud = mix(overlap,middle_cloud,smoothstep(0.0,10.0,middle_phase));
        }
        if (low_phase<10.0) {
            vec3 overlap = lower_cloud_ink(texture(TEXTURE,vec2(152.0+low_phase,drift_y)/dimensions).rgb);
            low_cloud = mix(overlap,low_cloud,smoothstep(0.0,10.0,low_phase));
        }
        vec3 shifted = mix(middle_cloud,low_cloud,smoothstep(160.0,164.0,p.y));
        vec3 fixed_ink = max(raw-lower_cloud_ink(raw),vec3(0.0));
        raw = mix(raw,max(fixed_ink,shifted),lower_mix);
        cloud_density = length(raw);
    }
    // The smaller painted moon is replaced by the existing procedural
    // crescent; its colored rim must never be swept along with clouds.
    float old_moon = smoothstep(13.0,15.0,p.x)*(1.0-smoothstep(34.0,36.0,p.x))*smoothstep(37.0,39.0,p.y)*(1.0-smoothstep(60.0,63.0,p.y));
    raw *= 1.0-old_moon;
    // Regrade only the cloud ink in open sky. Red brick, masonry,
    // reflections and the statue never use the cloud-only color.
    float cloud_area=max(sky,lower_band)*(1.0-solid_foreground(p));
    vec3 cloud_ink=lower_cloud_ink(raw)*cloud_area;
    float statue_near=texture(statue_matte,p/vec2(256.0,240.0)).r;
    vec3 c = harbor(max(raw-cloud_ink,vec3(0.0)),0,statue_near)+grade_cloud(cloud_ink);
    // Preserve the last few original flame pixels immediately above the
    // curved metallic lip. The metal below is still recolored; the fire,
    // including its base, must never acquire the stage palette's hue.
    vec2 fire_texel=p*vec2(1295.0/256.0,1215.0/240.0);
    float fire_across=clamp(fire_texel.x-857.0,-37.0,29.0);
    float fire_rim=340.0+fire_across*fire_across*(fire_across<0.0?0.00875:0.00476);
    float above_lip=smoothstep(0.0,0.95,(fire_rim-fire_texel.y)*(240.0/1215.0));
    vec3 original_flame=texture(TEXTURE,p/vec2(256.0,240.0)).rgb;
    float flame_ink=smoothstep(0.08,0.24,original_flame.r)*(1.0-smoothstep(0.23,0.55,original_flame.b/max(original_flame.r,0.003)));
    float flame_region=step(157.0,p.x)*step(p.x,183.0)*step(48.0,p.y)*above_lip;
    c=mix(c,original_flame,flame_region*flame_ink);
    if(window_mask>0.001 && statue_near<0.01){
        // Wide-screen copies use independent seeds too. Neither outline nor
        // waterside reflections flash; each small window cluster cycles slowly.
        vec2 pane_id=floor(pane_coord*vec2(1.65,0.90));
        float region_seed=wide_extension?floor((viewport.x-pane_coord.x)/9.0):0.0;
        float seed=hash21(pane_id+vec2(region_seed*13.0,region_seed*3.0));
        float phase=sin(t*(0.75+seed*0.95)+seed*51.0);
        float pulse=smoothstep(-0.05,0.78,phase)*step(0.25,seed);
        c*=1.0-0.72*window_mask*pulse;
    }
    bool clear_sky = p.y<100.0 && (p.x<156.0 || p.y<11.5 || p.x<179.0 || p.y>88.0);
    // A broader ivory crescent, independent of the level palette.
    vec2 moon = moon_position(viewport,p)-vec2(23.7,50.1);
    float radius = length(moon);
    if (radius<12.0) {
        float disk = 1.0-smoothstep(9.45,9.80,radius);
        float terminator = length(moon+vec2(5.7,5.0));
        float lit = smoothstep(9.95,10.42,terminator);
        float grain = noise2(moon*2.45)*0.085+noise2(moon*0.84)*0.095;
        float maria = noise2(moon*0.35+8.4)*0.68+noise2(moon*1.3)*0.32;
        float relief = 0.91+grain-0.24*smoothstep(0.50,0.78,maria);
        relief -= 0.10*smoothstep(8.1,9.8,radius);
        relief += crater(moon,vec2(5.74,2.72),1.12);
        relief += crater(moon,vec2(7.58,1.37),0.51);
        relief += crater(moon,vec2(6.42,-3.3),0.77);
        relief += crater(moon,vec2(7.65,-2.22),0.36);
        relief += crater(moon,vec2(1.73,7.05),0.92);
        relief += crater(moon,vec2(-2.31,6.51),0.56);
        relief += crater(moon,vec2(3.26,5.04),0.42);
        relief += crater(moon,vec2(-0.46,8.15),0.44);
        relief += crater(moon,vec2(5.37,5.62),0.61);
        vec3 ivory = mix(vec3(0.92,0.86,0.73),vec3(1.0,0.985,0.92),smoothstep(10.0,13.0,terminator));
        c = ivory*relief*disk*lit;
    }
    bool metal = p.x>156.0 && p.x<181.0 && p.y>62.0;
    if (clear_sky && !metal && radius>11.0) {
        c += starlight(wide_extension ? viewport : p,t)*(1.0-smoothstep(0.03,0.4,length(raw)));
    }
    if(p.x>150.0 && p.x<195.0 && p.y>14.0 && p.y<83.0) {
        c = fire(p,t,c);
    }
    // Extend the night sky and lower harbor without stretching the statue.
    if(world_screen.y<0.0){
        float blend = smoothstep(-12.0,0.0,world_screen.y);
        vec3 upper = vec3(0.009,0.014,0.031)+starlight(world_screen,t);
        c = mix(upper,c,blend);
    } else if(world_screen.y>239.8){
        float fade = smoothstep(239.8,299.0,world_screen.y);
        c = mix(c,vec3(0.009,0.014,0.031),fade);
    }
    float cover = solid_foreground(p);
    float old_light=max(c.r,max(c.g,c.b));
    if(p.y<100.0 && (p.x<157.0 || p.x>181.0)) {
        cover=max(cover,0.86*smoothstep(0.015,0.85,cloud_density));
    } else {
        cover=max(cover,smoothstep(0.025,0.42,old_light));
    }
    if(world_screen.y<0.0) { cover=clamp(max(c.r,max(c.g,c.b)),0.0,1.0); }
    else if(radius<9.8 || world_screen.y>239.8) { cover=1.0; }
    themed=vec4(c,max(cover,old_light))*landmark_weights.x;
    }
    if(landmark_weights.y>0.00001) {
        themed+=render_landmark(1,screen,world_screen,viewport,t)*landmark_weights.y;
    }
    if(landmark_weights.z>0.00001) {
        themed+=render_landmark(2,screen,world_screen,viewport,t)*landmark_weights.z;
    }
    vec3 c=themed.rgb;
    float cover=themed.a;
    float light=max(c.r,max(c.g,c.b));
    COLOR = vec4(c,max(cover,light));
    }

}
