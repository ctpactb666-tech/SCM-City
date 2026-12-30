"""Bake the drivable mountain pass and its elevation field into one offline asset."""
from pathlib import Path
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import map_coordinates
from scipy.spatial import cKDTree

# X, Z, elevation in metres. A pair of constant-height keys pins every home.
main = [
 (-96,-766,0),(-96,-819,3),(-78,-877,10),(-13,-931,20),(90,-980,34),
 (147,-998,40),(204,-998,42),(254,-998,42),(310,-998,42),(373,-1000,51),
 (426,-1028,61),(440,-1072,65),(423,-1115,70),(345,-1146,78),(223,-1152,87),
 (136,-1152,95),(68,-1152,95),(1,-1152,95),(-120,-1152,104),(-278,-1138,118),
 (-370,-1164,126),(-404,-1227,132),(-391,-1298,138),(-335,-1340,141),
 (-284,-1352,144),(-235,-1352,144),(-183,-1352,144),(-35,-1352,155),
 (120,-1352,172),(180,-1352,172),(240,-1352,172),(354,-1359,183),(444,-1399,196),
 (483,-1484,204),(441,-1572,210),(352,-1604,216),(311,-1604,219),(249,-1604,219),
 (190,-1604,219),(99,-1604,231),(42,-1604,231),(-11,-1604,231),(-86,-1604,241),
 (-148,-1604,241),(-203,-1604,241),(-297,-1593,225),(-435,-1570,200),
 (-528,-1481,175),(-551,-1300,145),(-545,-1126,106),(-509,-976,65),
 (-427,-906,40),(-384,-840,14),(-384,-795,3),(-384,-766,0)]
# The south-facing limestone terrace is reserved for the future coastal villas.
spur=[(440,-1072,65),(492,-1072,65),(537,-1040,65),(548,-984,65),
      (548,-935,65),(563,-891,65),(603,-872,65),(659,-872,65),(737,-872,65)]
# Each plateau includes the lane in front of it and its private carport.
homes=[(254,-998,42),(68,-1152,95),(-235,-1352,144),(180,-1352,172),(249,-1604,219),(-148,-1604,241)]
def route(rows):
 v=np.array(rows)
 t=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v[:,:2],axis=0),axis=1))]
 u=np.linspace(0,t[-1],int(t[-1]/2.8)+1)
 xy=CubicSpline(t,v[:,:2],bc_type="natural")(u)
 for x,z,h in homes+[(42,-1604,231)]:
  w=1-smooth(31,53,np.abs(xy[:,0]-x))
  xy[:,1]+=np.where(np.abs(xy[:,1]-z)<18,w*(z-xy[:,1]),0)
 return np.column_stack((xy[:,0],PchipInterpolator(t,v[:,2])(u),xy[:,1]))
def smooth(a,b,t):
 x=np.clip((t-a)/(b-a),0,1)
 return x*x*(3-2*x)
def build():
 rng=np.random.default_rng(72631)
 routes=[route(main),route(spur)]
 roads=np.vstack(routes)
 tree=cKDTree(roads[:,[0,2]])
 x,z=np.meshgrid(np.arange(-780,925,6.),np.arange(-766,-2183,-6.))
 def noise(scale):
  return map_coordinates(rng.normal(size=(int(1450/scale)+6,int(1720/scale)+6)),[(z+2190)/scale+1,(x+780)/scale+1],order=3)
 d,i=tree.query(np.stack([x,z],-1))
 h=roads[i,1]
 f=smooth(766,1880,-z)
 a=1-np.clip(abs(noise(143)*.58+noise(47)*.22),0.,1.)
 # Long profiles rather than a trench dug into a noisy table.
 high=32+f*244+(a-.54)*(49+28*f)+7*noise(55)+3*noise(18)
 high+=smooth(1640,2020,-z)*(86+109*a+21*noise(60))
 high+=smooth(506,770,abs(x))*smooth(850,1390,-z)*(82+58*a)
 high-=np.exp(-((x-182)/226)**2-((z+1250)/160)**2)*54
 high*=smooth(770,1010,-z)
 y=h-.52+smooth(16,87,d)*(high-h+.52)
 # Keep the terminal and approach at Marina clear.
 y*=smooth(0,55,np.maximum(abs(x+288)-29,abs(z+824)-74))
 for cx,cz,ch in homes:
  y=ch-.45+(y-ch+.45)*smooth(0,27,np.maximum(abs(x-cx)-34,abs(z-cz+21)-29))
 pad=np.maximum(abs(x-42)-38,abs(z+1646)-55)
 y=230.5+(y-230.5)*smooth(0,28,pad)
 shelf=np.maximum(abs(x-649)-116,abs(z+841)-53)
 y=64.45+(y-64.45)*smooth(0,29,shelf)
 edge=smooth(801+noise(44)*5,768,-z)
 y-=edge*smooth(465,521,x)*(77+6*noise(18))
 y+=smooth(805,780,-z)*smooth(493,520,x)*noise(9)*4
 y-=smooth(753,848,x)*96
 y=np.where(x>790,np.minimum(y,high*smooth(923,790,x)-3),y)
 vegetation=(d>21)&(y>4)&(y<300)&(shelf>6)&(pad>9)&(x<799)
 for cx,cz,ch in homes:vegetation&=(abs(x-cx)>37)|(abs(z-cz+20)>30)
 slope=np.hypot(*np.gradient(y,6.))
 rows,cols=np.where(vegetation&(slope<1.46)&(rng.random(x.shape)<(.29+.15*noise(76))))
 trees=np.stack([x[rows,cols],y[rows,cols]-.5,z[rows,cols]],1)
 dest=Path(__file__).parent/'client/models/north.scmr'
 with dest.open('wb') as out:
  for array in [*routes,trees,y]:
   out.write(np.uint32(array.size).tobytes())
   out.write(array.astype('<f4').tobytes())
 print('North',y.shape,len(trees),'pines',[(int(np.linalg.norm(np.diff(r,axis=0),axis=1).sum()),round(float(np.max(abs(np.diff(r[:,1])))/2.8),2)) for r in routes])
if __name__=='__main__':build()
