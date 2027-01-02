"""Bake the drivable mountain pass and its elevation field into one offline asset."""
from pathlib import Path
import numpy as np
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.ndimage import map_coordinates, gaussian_filter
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
 # Side roads lead to the two tarns. The access curves share a surveyed
 # point with the main carriageway and end on level, treeless ground.
 trails=[route([(136,-1152,95),(138,-1192,95),(117,-1223,99),(79,-1241,106),(47,-1240,106)]),
         route([(-435,-1570,200),(-468,-1609,200),(-478,-1655,205),(-444,-1681,213),(-394,-1680,219),(-346,-1674,223),(-289,-1677,223)])]
 roads=np.vstack(routes+trails)
 tree=cKDTree(roads[:,[0,2]])
 x,z=np.meshgrid(np.arange(-780,925,6.),np.arange(-766,-2183,-6.))
 def noise(scale):
  return map_coordinates(rng.normal(size=(int(1450/scale)+6,int(1720/scale)+6)),[(z+2190)/scale+1,(x+780)/scale+1],order=3)
 d,i=tree.query(np.stack([x,z],-1))
 h=roads[i,1]
 # The main watershed has an asymmetric crest, low saddles and two
 # drainage basins. Reduce relief near travelled routes, not the entire valley.
 north=-z
 def hill(u,v,rx,rz,a):
  return a*np.exp(-((x-u)/rx)**2-((north-v)/rz)**2)
 warp=noise(146)*21+noise(68)*7
 crest=1850+103*np.sin(x*.006)+warp
 relief=(hill(440,1830,325,246,128)+hill(596,1395,246,319,121)+
         hill(-490,1790,237,232,99)+hill(180,1474,237,153,43))
 base=12+249*smooth(810,1650,north)+relief+71*np.exp(-((north-crest)/115)**2)
 ribs=1-np.minimum(1,np.abs(noise(103)*.68+noise(51)*.24))
 high=base+(ribs-.55)*(16+relief*.52)+noise(53)*6+noise(21)*1.7+noise(9)*.54
 high-=hill(-180,1250,302,176,27)+hill(120,1030,294,109,32)
 high*=smooth(766,960,north)
 # Taper into the ocean before the edge of every tile. No exposed vertical seam.
 coast=np.minimum.reduce([(x+780)/201.,(924-x)/np.where(north<940,150.,239.),(2182-north)/319.])
 high=(high+9)*smooth(.085,.97,coast+.065*noise(91)) - 9
 high=np.where((x>-480)&(x<475),np.maximum(high,0.),high)
 high=np.where(north>1850.,(high+8)*smooth(.06,.68,(2182-north)/319.+warp*.002)-8,high)
 high-=smooth(454,545,x)*(1-smooth(779,897,north))*77
 # Interpolate opposing slopes rather than giving the nearest road an
 # abrupt rectangular territory. Clamp the final grade at the shoulders.
 w=np.exp(-((d/42.)**2))
 profile=gaussian_filter(w*h,6.)/np.maximum(gaussian_filter(w,6.),1e-7)
 y=profile+(high-profile)*smooth(22,132,d)
 y=gaussian_filter(y,.86)
 y=h-.44+smooth(12,46,d)*np.clip(y-h+.44,-d*.61,d*.67)
 for cx,cz,rx,rz,alt in [(-120,-1240,120,49,105),(-278,-1825,172,99,222)]:
  dx=(x-cx)/rx
  dz=(z-cz)/rz
  angle=np.arctan2(dz,dx)
  radius=np.hypot(dx,dz)/(1+.098*np.sin(3*angle+.4)+.065*np.cos(5*angle)+.023*np.cos(9*angle))
  bank=alt+np.clip((radius-1)*rz*.35,-8,5)+noise(13)*.38
  y+=(bank-y)*(1-smooth(1.09,1.58,radius))*smooth(13,29,d)
 # Keep the terminal and approach at Marina clear.
 y*=smooth(0,55,np.maximum(abs(x+288)-29,abs(z+824)-74))
 for cx,cz,ch in homes:
  y=ch-.45+(y-ch+.45)*smooth(0,27,np.maximum(abs(x-cx)-34,abs(z-cz+21)-29))
 pad=np.maximum(abs(x-42)-38,abs(z+1646)-55)
 y=230.5+(y-230.5)*smooth(0,28,pad)
 shelf=np.maximum(abs(x-649)-116,abs(z+841)-53)
 y=64.45+(y-64.45)*smooth(0,29,shelf)
 # Relax sharp nearest-road boundaries while preserving actual garage,
 # runway and carriageway heights. The forest floor stays continuous.
 mask=np.minimum(smooth(13,28,d),smooth(0,40,pad))
 for cx,cz,ch in homes:mask*=smooth(0,28,np.maximum(abs(x-cx)-34,abs(z-cz+21)-29))
 for cx,cz,rx,rz in [(-120,-1240,120,49),(-278,-1825,172,99)]:
  mask*=smooth(1.11,1.52,np.hypot((x-cx)/rx,(z-cz)/rz))
 mask*=smooth(0,25,shelf)
 for _ in range(9):y+=.56*mask*(gaussian_filter(y,2.25)-y)
 # Valleys continue through the rear ridge. Undercut the promontories
 # progressively, especially at the old hard north and west tile limits.
 margin=np.minimum.reduce([x+780.,924.-x,2182.-north])
 shoulder=smooth(36.,210.,margin+.56*warp+13*noise(53))
 preserve=y.copy()
 y=(y+8)*(.44+.56*shoulder)*smooth(23,105,margin)-8
 rocky=noise(18)*1.88+noise(41)*3.4+noise(8)*.72
 ribs=np.abs(noise(56)+.37*noise(25)+.14*noise(12))
 y+=mask*(noise(27)*1.16+smooth(27.,110.,d)*smooth(52.,130.,margin)*
          (rocky+smooth(190.,345.,y)*(ribs-.73)*11.3))
 # Rolling shoreline with low tidal inlets on the western side.
 y+=smooth(934.,1362.,north)*smooth(0.,87.,margin)*(1-smooth(88.,195.,margin))*noise(58)*7.
 y=preserve+(y-preserve)*smooth(14.,42.,d)
 # A gentle positive grade across the grass between the city and the
 # mountain. No below-sea-level strip across the first drivable metres.
 entry=smooth(779.,845.,north)*4.3
 y+=np.maximum(0.,entry-y)*(1-smooth(807.,862.,north))*(1-smooth(400.,475.,abs(x)))*smooth(13.,29.,d)
 # Preserve the airport, chalets and lake shores where they abut the slopes.
 for cx,cz,ch in homes:
  y=ch-.45+(y-ch+.45)*smooth(0,21,np.maximum(abs(x-cx)-34,abs(z-cz+21)-29))
 vegetation=(d>19)&(y>4)&(y<324)&(shelf>6)&(pad>9)&(x<824)
 for cx,cz,rx,rz,alt in [(-120,-1240,120,49,105),(-278,-1825,172,99,222)]:
  vegetation&=(((x-cx)/rx)**2+((z-cz)/rz)**2>1.55)
 for cx,cz,ch in homes:vegetation&=(abs(x-cx)>37)|(abs(z-cz+20)>30)
 slope=np.hypot(*np.gradient(y,6.))
 rows,cols=np.where(vegetation&(slope<.94)&(rng.random(x.shape)<(.258+.22*noise(59))))
 dr,dc=rng.uniform(-.43,.43,(2,len(rows)))
 height=map_coordinates(y,[rows+dr,cols+dc],order=1)
 trees=np.stack([x[rows,cols]+dc*6,height-.44,z[rows,cols]-dr*6],1)
 dest=Path(__file__).parent/'client/models/north.scmr'
 with dest.open('wb') as out:
  for array in [*routes,trees,y,*trails]:
   out.write(np.uint32(array.size).tobytes())
   out.write(array.astype('<f4').tobytes())
 print('North',y.shape,len(trees),'pines',[(int(np.linalg.norm(np.diff(r,axis=0),axis=1).sum()),round(float(np.max(abs(np.diff(r[:,1])))/2.8),2)) for r in routes+trails])
 from moon_art import bake
 bake()
if __name__=='__main__':build()
