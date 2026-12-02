import moderngl, numpy as np, re, os, sys, math, time
# Offscreen preview of the pack on a tiny raytraced test scene (no Minecraft needed).
# Usage: pip install moderngl numpy pillow; python3 tools/preview/run.py [scene ...]
from PIL import Image
ROOT=os.environ.get('SHADER_ROOT') or os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','shaders')
H=os.path.dirname(os.path.abspath(__file__))
W,HH=960,540; SM=2048
ctx=moderngl.create_standalone_context(backend='egl', require=430)

def inc(path):
    out=[]
    for line in open(path).read().splitlines():
        m=re.match(r'\s*#include\s+"(.+)"',line)
        out.append(inc(os.path.join(ROOT,m.group(1).lstrip('/'))) if m else line)
    return "\n".join(out)
def frag(name):
    src=inc(os.path.join(ROOT,name)).replace('#version 330 compatibility','#version 330 core',1)
    if os.environ.get('NO_HWCMP'):
        src=src.replace('uniform sampler2DShadow shadowtex1;','uniform sampler2D shadowtex1R;\nfloat shadowTap(vec3 c){return step(c.z, texture(shadowtex1R, c.xy).r);}').replace('texture(shadowtex1, ','shadowTap(')
    return src
LIBS='#version 330 core\n'+"\n".join(inc(os.path.join(ROOT,'lib',l)) for l in ['settings.glsl','common.glsl','uniforms.glsl','distort.glsl'])
FSV='''#version 330 core
out vec2 texcoord; void main(){ vec2 p=vec2((gl_VertexID<<1)&2, gl_VertexID&2); texcoord=p; gl_Position=vec4(p*2.0-1.0,0.0,1.0);}'''
def prog(fs, vs=FSV): return ctx.program(vertex_shader=vs, fragment_shader=fs)

# --- programs ---
terr=frag('gbuffers_terrain.fsh')
terr=re.sub(r'^(flat )?in ', '', terr, flags=re.M).replace('void main()','void terrain_main()')
P_gbuf=prog(terr+'\n'+open(H+'/scene.glsl').read()+'\n'+open(H+'/gbuffer_main.glsl').read())
P_shadow=prog(LIBS+'\nlayout(location=0) out vec4 shadowColorOut;\n'+open(H+'/scene.glsl').read()+'\n'+open(H+'/shadow_main.glsl').read())
FRAME_VS=FSV if not os.path.exists(os.path.join(ROOT,'lib','frame.glsl')) else LIBS+'\n'+inc(os.path.join(ROOT,'lib','atmosphere.glsl'))+'\n#define FRAME_VARYINGS_OUT\n'+inc(os.path.join(ROOT,'lib','frame.glsl'))+'''
out vec2 texcoord; void main(){ vec2 p=vec2((gl_VertexID<<1)&2, gl_VertexID&2); texcoord=p; gl_Position=vec4(p*2.0-1.0,0.0,1.0); computeFrameConstants(); }'''
P_def=prog(frag('deferred.fsh'), FRAME_VS)
P_comp=prog(frag('composite.fsh'), FRAME_VS)
P_bloom=prog(frag('composite1.fsh')) if os.path.exists(os.path.join(ROOT,'composite1.fsh')) else None
P_fin=prog(frag('final.fsh'))
WVS='''#version 330 core
uniform mat4 gbufferModelView, gbufferProjection; uniform vec2 lm;
in vec3 in_pos;
out vec2 texcoord; out vec2 lmcoord; out vec4 glcolor; out vec3 viewNormal; out vec3 viewPos; out vec3 playerPos; flat out int blockId;
void main(){ texcoord=vec2(0.5); lmcoord=lm; glcolor=vec4(0.247,0.463,0.894,1.0); blockId=10008;
 viewNormal=mat3(gbufferModelView)*vec3(0,1,0); playerPos=in_pos; vec4 vp=gbufferModelView*vec4(in_pos,1.0); viewPos=vp.xyz; gl_Position=gbufferProjection*vp; }'''
P_water=prog(frag('gbuffers_water.fsh'), WVS)
P_blend=prog('''#version 330 core
uniform sampler2D base, over; in vec2 texcoord; out vec4 o;
void main(){ vec4 b=texture(base,texcoord), w=texture(over,texcoord); o=vec4(mix(b.rgb,w.rgb,w.a),1.0);}''')
P_dcopy=prog('''#version 330 core
uniform sampler2D src; in vec2 texcoord; void main(){ gl_FragDepth=texture(src,texcoord).r; }''')

# --- textures ---
def tex(dtype, comps=4, size=(W,HH)): return ctx.texture(size, comps, dtype=dtype)
white=ctx.texture((1,1),4,data=bytes([255]*4))
def dtex(size=(W,HH)):
    t=ctx.depth_texture(size); t.compare_func=''; return t

def lookat(eye, target, up=(0,1,0)):
    f=np.array(target,float)-eye; f/=np.linalg.norm(f)
    s=np.cross(f,up); s/=np.linalg.norm(s); u=np.cross(s,f)
    M=np.eye(4); M[0,:3]=s; M[1,:3]=u; M[2,:3]=-f; M[:3,3]=-M[:3,:3]@eye; return M
def persp(fov,a,n,f):
    t=1/math.tan(math.radians(fov)/2); M=np.zeros((4,4))
    M[0,0]=t/a; M[1,1]=t; M[2,2]=(f+n)/(n-f); M[2,3]=2*f*n/(n-f); M[3,2]=-1; return M
def ortho(l,r,b,t,n,f):
    M=np.eye(4); M[0,0]=2/(r-l); M[1,1]=2/(t-b); M[2,2]=-2/(f-n); M[0,3]=-(r+l)/(r-l); M[1,3]=-(t+b)/(t-b); M[2,3]=-(f+n)/(f-n); return M
def mat(M): return tuple(np.asarray(M,dtype='f4').T.flatten())

boxes=[]
def box(a,b,m): boxes.append((a,b,m))
box((-9.5,-1.7,-19.5),(-8.5,1.3,-18.5),1)              # trunk
for i in range(9): box((-1+i*1.2,-1.7,-4.6),(-0.8+i*1.2,-0.2,-4.4),3)  # fence posts
box((-1,-0.9,-4.55),(9,-0.75,-4.45),3); box((-1,-0.4,-4.55),(9,-0.25,-4.45),3)  # rails
# stone wall with window
box((8,-1.7,-24),(9,3.3,-19),0); box((8,-1.7,-17),(9,3.3,-12),0)
box((8,-1.7,-19),(9,0.3,-17),0); box((8,2.3,-19),(9,3.3,-17),0)
box((1,-1.7,-5.5),(2,-0.7,-4.7),2)                     # glowstone
box((12,-1.7,-30),(16,6,-26),0)                        # tower

TIMES={}
SHADOW_FILTER=moderngl.NEAREST if os.environ.get('GPU_LIKE') else moderngl.LINEAR
def timed(key, fn, reps=10):
    fn(); ctx.finish(); t=time.perf_counter()   # warm-up draw (software GL compiles lazily)
    for _ in range(reps): fn()
    ctx.finish(); TIMES.setdefault(key,[]).append((time.perf_counter()-t)/reps*1000)
def render(name, sunElev, sunAz, yaw, pitch, rain=0.0, skyLight=1.0, wet=None, thunder=0.0, bolt=0.0, eyeSky=240):
    sd=np.array([math.cos(math.radians(sunElev))*math.sin(math.radians(sunAz)), math.sin(math.radians(sunElev)),
                 -math.cos(math.radians(sunElev))*math.cos(math.radians(sunAz))])
    ld = sd if sd[1]>0 else -sd
    fw=np.array([math.cos(math.radians(pitch))*math.sin(math.radians(yaw)), math.sin(math.radians(pitch)), -math.cos(math.radians(pitch))*math.cos(math.radians(yaw))])
    MV=lookat(np.zeros(3), fw); P=persp(70,W/HH,0.05,256.0)
    SMV=lookat(ld*100.0, np.zeros(3), up=(0,0,1) if abs(ld[1])>0.99 else (0,1,0)); SP=ortho(-128,128,-128,128,0.05,256)
    U=dict(gbufferModelView=mat(MV), gbufferModelViewInverse=mat(np.linalg.inv(MV)), gbufferProjection=mat(P),
        gbufferProjectionInverse=mat(np.linalg.inv(P)), shadowModelView=mat(SMV), shadowModelViewInverse=mat(np.linalg.inv(SMV)),
        shadowProjection=mat(SP), shadowProjectionInverse=mat(np.linalg.inv(SP)),
        sunPosition=tuple((MV[:3,:3]@sd)*100), moonPosition=tuple((MV[:3,:3]@-sd)*100), shadowLightPosition=tuple((MV[:3,:3]@ld)*100),
        cameraPosition=(0.0,70.0,0.0), fogColor=(0.7,0.8,1.0), skyColor=(0.5,0.7,1.0), lightningBoltPosition=(0,0,0,bolt),
        frameTimeCounter=37.3, rainStrength=rain, wetness=rain if wet is None else wet, thunderStrength=thunder,
        viewWidth=float(W), viewHeight=float(HH), near=0.05, far=256.0, isEyeInWater=0, eyeBrightnessSmooth=(0,eyeSky),
        hasSkylight=True, resolution=(float(W),float(HH)), skyLight=skyLight, smRes=float(SM), lm=(0.0,skyLight),
        numBoxes=len(boxes), heldBlockLightValue=0, heldBlockLightValue2=0)
    def setu(p, samplers={}):
        for k,v in U.items():
            if k in p:
                try: p[k].value=v
                except Exception: p[k].value=int(v) if not isinstance(v,tuple) else v
        for k,i in (('boxMin',0),('boxMax',1),('boxMat',2)):
            if k in p: p[k].value=[b[i] for b in boxes]+([0] if i==2 else [(0,0,0)])*(20-len(boxes))
        for i,(k,t) in enumerate(samplers.items()):
            if k in p:
                if isinstance(t, moderngl.Sampler): t.use(i)
                else:
                    t.use(i); ctx.clear_samplers(i, i+1)
                p[k].value=i
    vao=lambda p: ctx.vertex_array(p, [])
    # shadow
    sdep=dtex((SM,SM)); scol=tex('f1',4,(SM,SM))
    fb=ctx.framebuffer([scol], sdep); fb.use(); fb.clear(1,1,1,1,depth=1.0)
    ctx.enable(moderngl.DEPTH_TEST); setu(P_shadow); vao(P_shadow).render(mode=moderngl.TRIANGLES, vertices=3)
    # gbuffer
    c0=tex('f2'); c1=tex('f2'); c2=tex('f1'); c3=tex('f2'); dep=dtex()
    fb=ctx.framebuffer([c0,c1,c2], dep); fb.use(); fb.clear(0,0,0,0,depth=1.0)
    setu(P_gbuf,{'gtexture':white}); vao(P_gbuf).render(vertices=3)
    ctx.disable(moderngl.DEPTH_TEST)
    scmp=ctx.sampler(texture=sdep, compare_func='<=', filter=(SHADOW_FILTER, SHADOW_FILTER), repeat_x=False, repeat_y=False)
    S=dict(colortex0=c0,colortex1=c1,colortex2=c2,colortex3=c3,depthtex0=dep,shadowtex0=sdep,shadowtex1=scmp,shadowtex1R=sdep,shadowcolor0=scol)
    lit=tex('f2'); f=ctx.framebuffer([lit]); f.use(); setu(P_def,S); timed('deferred', lambda: vao(P_def).render(vertices=3))
    # depthtex1 copy
    dep1=dtex(); f=ctx.framebuffer([], dep1); f.use(); ctx.enable(moderngl.DEPTH_TEST); ctx.depth_func='1'
    setu(P_dcopy,{'src':dep}); vao(P_dcopy).render(vertices=3); ctx.depth_func='<'
    # water quad
    wc=tex('f2'); f=ctx.framebuffer([wc,c1,c2], dep); f.use(); wc_clear=ctx.framebuffer([wc]); 
    wc_clear.use(); wc_clear.clear(0,0,0,0); f.use()
    q=np.array([[-4,-1.85,-16],[6,-1.85,-16],[6,-1.85,-7],[-4,-1.85,-16],[6,-1.85,-7],[-4,-1.85,-7]],'f4')
    vbo=ctx.buffer(q.tobytes()); setu(P_water,{'gtexture':white,'shadowtex0':sdep,'shadowtex1':scmp,'shadowtex1R':sdep,'shadowcolor0':scol})
    timed('water', lambda: ctx.vertex_array(P_water,[(vbo,'3f','in_pos')]).render(), 1); ctx.disable(moderngl.DEPTH_TEST)
    lit2=tex('f2'); f=ctx.framebuffer([lit2]); f.use(); setu(P_blend,{'base':lit,'over':wc}); vao(P_blend).render(vertices=3)
    # composite
    S.update(colortex0=lit2, depthtex0=dep, depthtex1=dep1)
    comp=tex('f2'); f=ctx.framebuffer([comp]); f.use(); setu(P_comp,S); timed('composite', lambda: vao(P_comp).render(vertices=3))
    if P_bloom is None:
        comp.build_mipmaps(); comp.filter=(moderngl.LINEAR_MIPMAP_LINEAR, moderngl.LINEAR)
        out=tex('f1'); f=ctx.framebuffer([out]); f.use(); setu(P_fin,{'colortex0':comp}); timed('final', lambda: vao(P_fin).render(vertices=3))
        img=Image.frombytes('RGBA',(W,HH),out.read()).transpose(Image.FLIP_TOP_BOTTOM).convert('RGB'); img.save(os.path.join(H,'out',name+'.png')); print('saved',name); return
    def bloom():
        comp.build_mipmaps(); comp.filter=(moderngl.LINEAR_MIPMAP_LINEAR, moderngl.LINEAR)
        vao(P_bloom).render(vertices=3)
    c4=tex('f2'); f=ctx.framebuffer([c4]); f.use(); f.viewport=(0,0,W//4,HH//4); setu(P_bloom,{'colortex0':comp})
    timed('bloom 1/4', bloom)
    comp.filter=(moderngl.LINEAR, moderngl.LINEAR)
    out=tex('f1'); f=ctx.framebuffer([out]); f.use(); setu(P_fin,{'colortex0':comp,'colortex4':c4}); timed('final', lambda: vao(P_fin).render(vertices=3))
    img=Image.frombytes('RGBA',(W,HH),out.read()).transpose(Image.FLIP_TOP_BOTTOM).convert('RGB')
    img.save(os.path.join(H,'out',name+'.png')); print('saved',name)

os.makedirs(H+'/out',exist_ok=True)
scenes={
 'noon':     dict(sunElev=55, sunAz=150, yaw=-20, pitch=-8),
 'afternoon_trees': dict(sunElev=22, sunAz=-60, yaw=-35, pitch=0),
 'sunset':   dict(sunElev=3, sunAz=0, yaw=0, pitch=4),
 'rain':     dict(sunElev=40, sunAz=150, yaw=-20, pitch=-8, rain=1.0, thunder=0.6),
 'night':    dict(sunElev=-40, sunAz=150, yaw=-20, pitch=-8),
 'through_leaves': dict(sunElev=11, sunAz=-26, yaw=-26, pitch=8),
 'cave':     dict(sunElev=50, sunAz=150, yaw=-20, pitch=-8, skyLight=0.0, eyeSky=0),
}
for n in (sys.argv[1:] or scenes): render(n, **scenes[n])

names=list(scenes)
ims=[Image.open(os.path.join(H,'out',n+'.png')) for n in names if os.path.exists(os.path.join(H,'out',n+'.png'))]
if len(ims)==len(names):
    g=Image.new('RGB',(W*2,HH*((len(ims)+1)//2)))
    for i,im in enumerate(ims): g.paste(im,((i%2)*W,(i//2)*HH))
    g.save(os.path.join(H,'out','preview_grid.png')); print('saved preview_grid')

if TIMES:
    print('avg ms per pass (software GL, relative cost only):')
    for k,v in TIMES.items(): print(f'  {k:10s} {sum(v)/len(v):7.2f}')
