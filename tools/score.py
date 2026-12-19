"""Original offline score and short interface sounds. Requires numpy and soundfile."""
from pathlib import Path
import sys
import numpy as np
import soundfile as sf

out = Path(__file__).resolve().parents[1] / "game" / "audio"
rate = 32000
rng = np.random.default_rng(27)
def hz(note):
    return 440 * 2**((note-69)/12)

def write(name, audio, vol=0.8):
    mix = audio / max(1e-4,np.max(np.abs(audio))) * vol
    with sf.SoundFile(out / (name+'.ogg'),'w',rate,1 if mix.ndim == 1 else 2,subtype='VORBIS') as s:
        for i in range(0,len(mix),4096):
            s.write(mix[i:i+4096])

def tone(note, dur, voice="harp", chirp=0):
    t = np.arange(round(rate*dur)) / rate
    f = hz(note)
    a = np.pi*2*(t*f + chirp*(1-np.exp(-15*t)))
    env = (1-np.exp(-200*t))*np.minimum(1,(dur-t)*14)
    if voice == "strings":
        return env*(np.sin(a+0.12*np.sin(t*30))+.28*np.sin(2.006*a)+.18*np.sin(3*a))*np.sin(np.pi*t/dur)**1.4
    if voice == "drum":
        return env*(np.sin(a+9*(1-np.exp(-42*t)))+rng.normal(0,.27,len(t)))*np.exp(-t*13)
    if voice == "shimmer":
        return env*(np.sin(a)+.31*np.sin(2.01*a)+.2*np.sin(3.23*a))*np.exp(-4*t)
    return env*(np.sin(a)+.4*np.sin(2.002*a)*np.exp(-5*t)+.26*np.sin(3.01*a)*np.exp(-8*t))*np.exp(-3*t)

def loop(fast):
    beat = .5 if fast else .75
    n = round(beat*64*rate)
    mix = np.zeros((n,2))
    def play(b,note,dur,v,amp,pan):
        sound = tone(note,dur*beat,v)*amp
        idx = (round(b*beat*rate)+np.arange(len(sound))) % n
        mix[idx,0] += sound*(1-pan)
        mix[idx,1] += sound*pan
    chords = [(50,57,62,65),(46,53,62,65),(53,60,64,69),(48,55,60,64),
              (43,50,58,65),(46,53,62,69),(45,52,61,64),(50,57,62,65)]
    tune = [[74,77,81,84,81,77],[74,81,79,77,72,74],[72,77,76,72,69,65],[67,72,74,76,79,76],
            [70,74,77,81,79,77],[74,72,70,69,65,70],[69,73,76,79,76,73],[74,81,77,76,74,69]]
    for i in range(16):
        start = i*4
        ch = chords[i%8]
        for j,pitch in enumerate(ch):
            play(start-.25,pitch,4.7,"strings",.22,.25+j*.15)
        for j in range(8):
            play(start+j/2,ch[[0,1,2,3,2,1,3,2][j]]+(0 if fast else 12),1.7,"harp",.16 if j else .27,.32+.38*(j%2))
        for j,b in enumerate([0,.75,1.5,2,3,3.5]):
            if (i<8 and j in (1,4)) or (i%4==3 and b>=2): continue
            play(start+b,tune[i%8][j]+(12 if i>7 and not fast else 0),2,"shimmer" if not fast else "harp",.31,.54)
        if fast:
            for b in [0,1.5,2,3.5]:
                play(start+b,35 if b==0 else 40,.8,"drum",.55,.5)
            for b in [1,3]:
                play(start+b,50,.55,"drum",.3,.4)
    for delay,gain in [(.26,.18),(.52,.11),(.76,.065)]:
        mix += np.roll(mix[:,::-1],round(delay*rate),axis=0)*gain
    write('siege' if fast else 'dawn',mix,.56)

def weapon_sounds():
    # Short, contrasting envelopes with a separate noise stream for repeatable synthesis.
    t = np.arange(round(rate*.32))/rate
    hiss = np.random.default_rng(334).standard_normal(len(t))
    smooth = np.convolve(hiss,np.ones(24)/24,mode='same')
    env = (1-np.exp(-460*t))*np.exp(-16*t)*np.minimum(1,(.32-t)*50)
    phase = 2*np.pi
    fire = np.sin(phase*(t*106 + 24*(1-np.exp(-17*t)))) + smooth*2.8
    ice = np.sin(phase*1046*t) + .55*np.sin(phase*1575*t)+.31*np.sin(phase*2507*t)
    lightning = .44*hiss + np.sin(phase*233*t + 8*np.sin(phase*89*t))
    lightning *= .34 + .66*np.square(np.cos(phase*13*t))
    shell = np.sin(phase*(69*t + 4*(1-np.exp(-96*t)))) + smooth + .23*hiss*np.exp(-50*t)
    acid = .55*smooth + np.sin(phase*(t*260+860*t*t)+2*np.sin(phase*t*29))
    lance = .7*smooth + np.sin(phase*(920*t-1400*t*t)) + .32*np.sin(phase*1740*t)
    harp = np.sin(phase*587*t)+.64*np.sin(phase*880*t)+.33*np.sin(phase*1174*t)
    raven = np.sin(phase*(380*t+6*(1-np.exp(-24*t))))+.48*smooth+.24*np.sin(phase*173*t)
    for n,sound in enumerate([fire,ice,lightning,shell,acid,lance,harp,raven],1):
        if '--vanguard' in sys.argv and n<6:
            continue
        write('attack'+str(n),sound*env,.27 if n!=4 else .33)

def ultimate_sounds():
    motifs = [[50,57,62,69,74], [86,81,77,74,69,81], [45,52,57,64,69,76,81]]
    for i,notes in enumerate(motifs):
        mix = np.zeros((round(rate*1.28),2))
        for j,note in enumerate(notes):
            gap = [.090,.084,.064][i]
            pan = .20+.58*(j%2)
            pos = round(rate*gap*j)
            timbre = ['harp','shimmer','harp'][i]
            x = tone(note,.77,timbre,chirp=(1.8 if i==2 else 0))
            if i==0:
                x += .40*tone(note+12,.77,'strings')
            elif i==1:
                x += .28*tone(note+12,.77,'shimmer')
            else:
                x += .42*np.exp(-12*np.arange(len(x))/rate)*tone(note-12,.77,'harp',12)
            mix[pos:pos+len(x),0] += x*(1-pan)
            mix[pos:pos+len(x),1] += x*pan
        write('ultimate'+str(i),mix,.58)

if '--heroes' in sys.argv:
    ultimate_sounds()
    raise SystemExit
weapon_sounds()
if '--weapons' in sys.argv or '--vanguard' in sys.argv:
    raise SystemExit

ultimate_sounds()
for fast in [False,True]:
    loop(fast)
for name,notes in {'win':[62,69,74,77,81,86], 'defeat':[65,60,57,50], 'merge':[72,79,84,88],
                   'deploy':[67,74], 'select':[81], 'alarm':[45,45,45], 'skill':[57,64,69,76,81,88]}.items():
    gap = .085 if name not in ('win','alarm','defeat') else .17
    length = .18 if name=='select' else .85
    a = np.zeros(round(rate*(length+len(notes)*gap)))
    for i,p in enumerate(notes):
        x = tone(p,length,'shimmer' if name not in ('alarm','defeat') else 'harp')
        idx = round(i*gap*rate)
        a[idx:idx+len(x)] += x
    write(name,a,.54)
write('impact',tone(48,.24,'drum'),.43)
write('shot',tone(73,.12,'harp',18),.20)
write('break',tone(33,.5,'drum')+.17*tone(57,.5,'harp',8),.72)
