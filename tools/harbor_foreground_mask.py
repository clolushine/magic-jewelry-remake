'''Generate the harbor statue occlusion matte from the existing local artwork.
The input RGB artwork is never changed. Distinct golden crown/torch and magenta
statue inks are detected in the statue's loose extent; closed internal recesses
are kept opaque so clouds cannot pass through the figure.
'''
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter
import numpy as np

root=Path(__file__).resolve().parents[1]
folder=root/'game/assets/generated/harbor'
if not folder.exists(): folder=root/'assets/generated/harbor'
src=Image.open(folder/'harbor.png').convert('RGB')
rgb=np.asarray(src,dtype=np.float32)
h,w=rgb.shape[:2]
y,x=np.indices((h,w))
# These are loose bounds only; actual contour comes from the artwork colors.
scale_x=w/1295.0
scale_y=h/1215.0
X=x/scale_x; Y=y/scale_y
edge=np.interp(Y,[0,260,350,425,500,650,720,800,900,965,1030,1120,1215],
  [1295,780,780,790,810,820,828,810,840,850,810,760,715])
r,g,b=rgb[:,:,0],rgb[:,:,1],rgb[:,:,2]
ink=r>9
magenta=ink & (b>r*.17) & (b>6)
torch=((X>780)&(X<935)&(Y>250)&(Y<430))
crown=((X>915)&(X<1250)&(Y>490)&(Y<690))
gold=ink & (g>r*.52) & (g>20) & (torch|crown)
candidate=(X>=edge)&(Y>=255)&(magenta|gold)
# The leftmost city must stay outside the statue matte beneath the horizon.
city_exclude=(Y>945)&(X<np.interp(Y,[945,1010,1080,1140,1215],[865,855,823,770,715]))
candidate &= ~city_exclude
mask=Image.fromarray((candidate*255).astype('uint8'),'L')
mask=mask.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
# Keep the connected statue rather than unrelated magenta points in cloud textures.
seed=(round(1090*scale_x),round(900*scale_y))
assert mask.getpixel(seed)==255, "foreground seed is not inside the statue"
ImageDraw.floodfill(mask,seed,128)
mask=Image.fromarray(((np.asarray(mask)==128)*255).astype('uint8'),'L')
mask=mask.filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
# Fill dark ink and open-to-frame folds within the actual connected silhouette.
# Keep the negative space between the raised arm and crown spikes.
m=np.asarray(mask).copy()
for row in range(h):
    Y0=row/scale_y
    if Y0>=760:
        xs=np.flatnonzero(m[row])
        if len(xs): m[row,xs[0]:xs[-1]+1]=255
    elif 335<=Y0<760:
        arm_limit=int(np.interp(Y0,[335,420,500,580,630,660,690,710,760],[940,935,915,909,921,931,948,970,1000])*scale_x)
        xs=np.flatnonzero(m[row,:arm_limit])
        if len(xs): m[row,xs[0]:xs[-1]+1]=255
        if Y0>=655:
            face_left=int(1000*scale_x)
            xs=np.flatnonzero(m[row,face_left:])
            if len(xs): m[row,face_left+xs[0]:face_left+xs[-1]+1]=255
mask=Image.fromarray(m,'L')
# Flood from exterior on a padded canvas, keeping internal black recesses.
pad=Image.new('L',(w+2,h+2),0)
pad.paste(mask,(1,1))
ImageDraw.floodfill(pad,(0,0),128)
inside=np.asarray(pad.crop((1,1,w+1,h+1)))!=128
# Trace the actual red right-hand arm edge. The red folds have very little
# blue and were being mistaken for orange cloud ink by the generic detector.
# Measured source-image contour anchors constrain the local search (pixels,
# 1295x1215 source); the per-row ink edge follows the actual outline.
arm_y=[415,425,435,445,455,465,475,485,495,505,515,525,535,545,555,565,575,585,595,605,615,625,635,645,655,665,675,685,695,705,715,725,735,745,755,765]
arm_x=[897,874,882,887,893,894,896,895,895,897,899,901,904,906,908,912,916,919,922,925,928,930,932,933,936,947,952,958,965,967,965,972,974,989,996,1012]
right=np.interp(np.arange(h)/scale_y,arm_y,arm_x)*scale_x
for row in range(round(415*scale_y),min(h,round(766*scale_y))):
    pivot=round(right[row]); lo=max(0,pivot-round(4*scale_x)); hi=min(w,pivot+round(4*scale_x)+1)
    lit=np.flatnonzero(np.max(rgb[row,lo:hi],axis=1)>7)
    if len(lit): right[row]=lo+lit[-1]
# Re-open the genuine negative space between sleeve and head/crown. Thin
# crown rays retain their own ink mask; don't cut into the raised arm.
arm_right=right[:,None]/scale_x
face_left=np.interp(Y,[500,600,655,665,675,685,695,705,715,725,735,745,755,765],
                     [1000,993,990,990,985,985,999,1003,1014,1017,1020,1022,1018,1014])
gap=(Y>=500)&(Y<766)&(X>arm_right+1)&(X<face_left-1)
# A one-pixel contour around real crown ink preserves thin pointed rays.
ray_ink=np.asarray(Image.fromarray((candidate*255).astype('uint8'),'L').filter(ImageFilter.MaxFilter(3)))>0
inside[gap] &= ray_ink[gap]
for row in range(round(415*scale_y),min(h,round(766*scale_y))):
    end=min(w-1,round(right[row])); xs=np.flatnonzero(inside[row,:end+1] & (x[row,:end+1]>=round(810*scale_x)))
    if len(xs): inside[row,xs[0]:end+1]=True
mask=Image.fromarray((inside*255).astype('uint8'),'L')
mask=mask.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.4))
# Regression: the formerly missing deep-red arm interior must be opaque,
# while clear negative space by the crown must remain transparent.
matte=np.asarray(mask)
strip=(Y>515)&(Y<695)&(X>arm_right-19)&(X<arm_right-5)&(r>30)
assert strip.sum()>1000 and (matte[strip]>=250).mean()>.98
clear=(Y>520)&(Y<690)&(X>arm_right+8)&(X<arm_right+35)&(np.max(rgb,axis=2)<7)
assert clear.sum()>1000 and (matte[clear]<10).mean()>.85
mask.save(folder/'statue_matte.png')
print('statue matte',mask.size)
