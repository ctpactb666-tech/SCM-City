"""Height, mineral albedo and fine relief for a seamless synthetic lunar globe."""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter

def bake():
    rng = np.random.default_rng(1168)
    width, height = 1024, 512
    y, x = np.indices((height, width))
    def noise(s):
        raw = rng.standard_normal((s, 2*s))
        return map_coordinates(raw, [s*y/height, 2*s*x/width], order=3, mode='grid-wrap')
    field = noise(6)*2.8 + noise(14)*1.15 + noise(31)*.72 + noise(64)*.34
    tone = 129 + noise(11)*10 + noise(27)*5 + noise(78)*4 + noise(143)*3.2
    # Basalt lowlands, terraces, bowl-shaped floors and bright ejecta aprons.
    for count,lo,hi in [(15,26,66),(130,8,26),(760,2.6,8),(3600,.84,3.8)]:
        for i in range(count):
            cx,cy = rng.uniform([0,8],[width,height-8])
            r = rng.uniform(lo,hi)
            stretch = max(.26,np.sin(np.pi*cy/height))
            w,h = int(1.85*r/stretch+1),int(1.85*r+1)
            u = np.arange(int(cx)-w,int(cx)+w+1)
            v = np.arange(max(0,int(cy)-h),min(height,int(cy)+h+1))
            sx,sy = np.meshgrid((u-cx)*stretch/r,(v-cy)/r)
            a = np.arctan2(sy,sx)
            b = np.hypot(sx,sy)*(1+.024*np.sin(5*a+cx)+.02*np.sin(9*a+cy))
            floor = np.clip(1.-b**2,0.,.77)
            rim = np.exp(-((b-.992)/.162)**2)
            rays = (.5+.5*np.cos(a*17+2.7*np.sin(a*7+cx)))**8*np.clip(1.65-b,0.,.63)
            profile = -floor+rim*.45+.17*rays
            if r>9: profile += .23*np.exp(-(b/.21)**2)
            key = np.ix_(v,u%width)
            field[key] += profile*min(10.,r*.44)
            tone[key] += rim*24+(rays*38 if r<27 else 0)-floor*(49 if r>24 else 8)
    field = gaussian_filter(field,.56,mode='wrap')
    # Blend polar samples to one value. A single byte encodes 12.5 cm.
    m = np.clip(np.minimum(height-1-y,y)/19,0,1)
    field = field*m + (1.-m)*field.mean(axis=1,keepdims=True)
    tone = tone*m + (1.-m)*tone.mean(axis=1,keepdims=True)
    data = np.dstack((128+8*field,tone,128+64*(field-gaussian_filter(field,1.25,mode='wrap'))))
    dest=Path(__file__).parent/'client/models/selen.scmr'
    dest.write_bytes(np.clip(np.rint(data),0,255).astype('u1').tobytes())

    # A separate red world with a fractured canyon floor, lava shields and caps.
    base = noise(6)*2.1 + noise(17)*.88 + noise(58)*.41
    t = np.sin(np.pi*y/height)
    field = base + .24*field
    canyon = np.exp(-((y-264.-9*np.sin(x*.042)-noise(32)*2.7)/6.)**2)
    field -= 7*canyon*np.exp(-((x-486.)/124.)**4)
    for cx,cy,r in [(318,236,63),(373,281,34),(342,314,26),(448,216,28)]:
        rr=np.hypot((x-cx)*t, y-cy)/r
        field += 12.7*np.exp(-rr**2*2)-3.4*np.exp(-rr**2*142)
    field = field*m+(1-m)*field.mean(axis=1,keepdims=True)
    tone=156+base*5+noise(24)*8+noise(141)*5+noise(13)*16
    data=np.dstack((128+8*field,tone,128+91*(field-gaussian_filter(field,1.35,mode='wrap'))))
    dest.with_name("ares.scmr").write_bytes(np.clip(np.rint(data),0,255).astype('u1').tobytes())

if __name__=='__main__':
    bake()
