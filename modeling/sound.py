"""Deterministic, original mono loops and one-shots. No downloaded samples."""
import math, random, wave, struct, pathlib
out=pathlib.Path("audio")
out.mkdir(exist_ok=True)
rate=22050
rng=random.Random(763)
def synth(name,duration,fn,loop=True):
    samples=[]
    low=0
    for i in range(round(rate*duration)):
        t=i/rate
        low=low*.91+rng.uniform(-1,1)*.09
        amp=fn(t,low)
        fade=min(1,t*150,(duration-t)*150) if not loop else 1
        samples.append(round(26000*max(-1,min(1,amp*fade))))
    with wave.open(str(out/(name+".wav")),"wb") as f:
        f.setparams((1,2,rate,len(samples),"NONE","not compressed"))
        f.writeframes(struct.pack("<%dh"%len(samples),*samples))
def tone(hz,t):return math.sin(2*math.pi*hz*t)
synth("apron",4,lambda t,n: n*.5+.12*tone(54,t)+.05*tone(108.5,t)+.015*tone(417,t)*tone(.25,t))
synth("motor",2,lambda t,n: .21*tone(80,t)+.17*tone(160,t)+.09*tone(318,t)+.035*tone(640,t)+n*.16)
synth("lift",2,lambda t,n: .22*tone(139,t)+.12*tone(279,t)+.04*tone(569,t)+n*.42)
synth("rollers",2,lambda t,n:(n*1.2+.25*tone(92,t)+.1*tone(924,t))*math.exp(-21*(t%.125))+n*.27+.12*tone(72,t))
synth("click",.29,lambda t,n: (n*1.8+.43*tone(280,t)+.16*tone(1287,t))*math.exp(-27*(t%.083))*math.exp(-9*t),False)
synth("reverse",1,lambda t,n:.36*tone(892,t)*max(0,tone(1,t))**.25)
synth("clear",.78,lambda t,n: (.33*tone(587,t)+.23*tone(880,t))*math.exp(-5*t)+(.5*tone(1174,t-.17)*math.exp(-6*(t-.17)) if t>.17 else 0),False)
synth("rain",5,lambda t,n: .9*n+.105*rng.uniform(-1,1)+.08*tone(93,t)*tone(.4,t))

# Suspended freight settles on the stops with a low impact followed by
# two shorter metal resonances. The pressure release follows a braking stop.
def settle(t,n):
    amp=(n*1.5+.41*tone(67,t)+.28*tone(123,t))*math.exp(-16*t)
    for delay,hz in ((.043,494),(.111,681)):
        if t>delay:
            x=t-delay
            amp+=(.23*tone(hz,x)+n*1.2)*math.exp(-23*x)
    return amp
synth("settle",.57,settle,False)
synth("pressure",.66,lambda t,n: (n*1.1+.29*rng.uniform(-1,1))*min(1,t*37)*math.exp(-6*t),False)
synth("tires",3,lambda t,n:.88*n+.05*tone(58,t)+.15*rng.uniform(-1,1))
synth("wiper",.48,lambda t,n:(n*1.2+.06*tone(136+47*t,t))*math.sin(math.pi*t/.48)**2,False)

# A distant two-spool engine bed. Blend the noise endpoints so that the
# six-second bed can loop as the game changes its pitch with distance.
rumble=0.
def flyby(t,n):
    global rumble
    rumble=.982*rumble+.018*n
    broad=(1.9*rumble+.52*n)*min(1,t*12,(6-t)*12)
    rotation=.053*tone(66,t)+.036*tone(68,t)+.029*tone(132,t)
    fan=.012*tone(439,t)+.008*tone(440.5,t)+.006*tone(658,t)
    return broad+rotation+fan*(1+.22*tone(2,t))
synth("departure",6,flyby)
# A short rubber thump followed by the loose metal in the drawbar.
def joint(t,n):
    impact=(.49*tone(83-108*t,t)+.74*n)*math.exp(-39*t)
    for delay,hz in ((.019,333),(.037,673),(.056,937)):
        if t>delay:
            u=t-delay
            impact+=(n*.51+.097*tone(hz,u))*math.exp(-48*u)
    return impact
synth("joint",.21,joint,False)

def latch(t,n):
    x=t-.068
    return (.43*n+.2*tone(653,t))*math.exp(-28*t)+(
        (1.25*n+.31*tone(176,x)+.18*tone(843,x)+.08*tone(1283,x))*math.exp(-23*x) if x>0 else 0.)
synth("latch",.39,latch,False)
