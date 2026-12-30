"""Generate short, original mono Foley and seamless motion beds at build time."""
from pathlib import Path
import numpy as np
from scipy.io.wavfile import write
out=Path(__file__).parent/'client/models'
rate=24000
rng=np.random.default_rng(763)
t=np.arange(rate*3)/rate
w=2*np.pi*t
def noise(points):
 freq=np.fft.rfftfreq(len(t),1/rate)
 z=np.fft.rfft(rng.standard_normal(len(t)))
 x=np.fft.irfft(z*np.interp(freq,[0]+[p[0] for p in points]+[12000],[0]+[p[1] for p in points]+[0]))
 return x/x.std()
def band(f):return noise([(f*.33,0),(f,1),(f*1.95,0)])
def hit(f,d,s=0):
 u=np.maximum(0,t-s)
 return band(f)*(1-np.exp(-u*2300))*np.exp(-d*u)
def save(name,x,dur=None):
 if dur:
  x=x[:round(rate*dur)].copy()
  x[-200:]*=np.linspace(1,0,200)
  x=np.tanh(x*2/np.max(np.abs(x)))
 else:x=np.tanh(.26*x/x.std())
 write(out/('fx_'+name+'.wav'),rate,(x*30000).astype('<i2'))
def build():
 global t,w
 original=t,w
 road=noise([(60,0),(130,.94),(370,.68),(1300,.24),(4350,.025),(8700,0)])
 rush=noise([(45,.1),(210,1),(470,.53),(980,.12),(3250,0)])
 save('road',road*(.85+.08*np.cos(5*w))+.28*band(870))
 save('skid',band(1250)+.38*band(2450)+.87*np.sin(865*w+5*np.sin(23*w)+8*np.sin(5*w)))
 save('wash',band(1200)*(.74+.19*np.sin(w*5)+.12*np.cos(w*9))+.63*road+.31*band(3700))
 save('rotor',(.96+np.cos(w*17)+.25*np.cos(w*34))**3*(.38*band(124)+np.sin(w*83))+.86*road+.23*band(510))
 save('wind',rush*(.86+.087*np.cos(3*w))+.134*band(1700))
 save('thrust',1.14*band(79)+.83*band(178)+.53*road+.5*band(570)+.17*band(2140))
 save('pump',band(193)+.59*band(89)+.37*np.sin(442*w+.46*np.cos(7*w))+.11*np.sin(891*w))
 save('heat',road+band(200)*.6+.44*band(1800)+.17*band(4900))
 save('cabin',.44*band(120)+.25*band(215)+.15*band(485)+.059*np.cos(w*173))
 save('rubber',hit(116,21)+.4*hit(360,23,.016)+.22*hit(1400,36,.06),.4)
 save('servo',(.42*band(270)+.14*band(850)+.19*np.sin(310*w+9*np.sin(w*3)))*np.minimum(1,t*18)*np.maximum(0,np.minimum(1,(1.48-t)*8))+.84*hit(180,23,1.42)+hit(80,16,1.47)+.4*hit(840,36,1.51),1.89)
 save('gear',hit(132,28)+.41*hit(713,44,.03)+.27*hit(221,28,.071),.29)
 save('step',hit(152,36)+.24*hit(830,27,.02)+.16*hit(3030,40,.016)+.44*hit(314,32,.079),.33)
 save('sand',hit(111,22)+.42*hit(1350,20,.02)+.24*hit(3780,15,.07),.46)
 save('deck',hit(147,24)+.45*hit(890,22,.046)+.37*np.sin(293*w)*np.exp(-t*16)+.31*hit(431,20,.088),.43)
 save('splash',hit(358,13)+.52*hit(900,19,.033)+.31*hit(2804,10,.05),.61)
 for i,(base,fall) in enumerate([(216,21),(142,14),(267,29)]):
  blast=hit(base,fall)+.64*hit(base*2.7,fall*2)+.84*hit(2350,92)+.47*hit(5020,126)
  save('shot'+str(i),blast+.28*np.roll(blast,1445)+.13*np.roll(blast,2738)+.22*hit(1046,58,.094)+.29*hit(311,7,.055),.79)
 # Eleven seconds, periodic modulation and independent low/high air layers.
 t=np.arange(rate*11)/rate
 w=2*np.pi*t
 gust=.73+.18*np.sin(w*3/11)+.09*np.cos(w*8/11)+.09*band(1.7)
 howl=noise([(115,0),(190,1),(225,.26),(310,0)])+.51*noise([(400,0),(463,1),(514,0)])
 rumble=noise([(28,0),(55,1),(103,.72),(165,.04),(260,0)])
 air=noise([(150,0),(350,1),(800,.5),(2300,.17),(7200,0)])
 save('gale',rumble*.8+howl*gust**3*.49+air*gust*.58+band(2000)*.09*gust**2)
 save('crack',hit(140,12)+.73*hit(80,4,.075)+.76*hit(1100,32)+.49*hit(3700,59)+.38*hit(580,9,.16)+.34*hit(153,4,.43),2.3)
 t,w=original
if __name__=='__main__':build()
