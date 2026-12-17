# How loud every song, engine, effect and background comes out in the game (LUFS), from the
# levels in game/sfx.gd. Run from the project folder: python3 tools/loudness.py (needs ffmpeg).
# Every world must match Green hills: see "Loudness" in docs/GAME_PLAN.md.
import subprocess,re,sys,json
src=open("game/sfx.gd").read()
def block(n): 
    i=src.index(n); j=src.index("{",i); d=0
    for k in range(j,len(src)):
        d+=src[k]=="{"; d-=src[k]=="}"
        if d==0: return re.sub(r"#.*","",src[j+1:k])
sounds={m[0]:re.findall(r'"([^"]+)"',m[1]) for m in re.findall(r'(\w+) = \[([^\]]*)\]',block("const SOUNDS :="))}
num=lambda n:{a:float(b) for a,b in re.findall(r'(\w+) = (-?[\d.]+)',block(n))} if n in src else {}
level,kdb,kpitch,keydb,wdb=num("const LEVEL :="),num("const ENGINE_KIND_DB"),num("const ENGINE_KIND_PITCH"),num("const ENGINE_KEY_DB"),num("const WORLD_DB")
songdb,ambdb=num("const SONG_DB"),num("const AMBIENCE_KIND_DB")
eng={m[0]:(m[1],float(m[2])) for m in re.findall(r'(\w+) = \["(\w+)", ([\d.]+)\]',block("const ENGINE :="))}
songs={m[0]:re.findall(r'"([^"]+)"',m[1]) for m in re.findall(r'(\w+) = \[([^\]]*)\]',block("const WORLD_MUSIC"))}
c=lambda n:sum(float(x) for x in re.findall(r'-?\d+\.\d+',re.search(r'const %s := ([^#\n]*)'%n,src)[1].replace(" - "," -")))
E,A,M,X=c("ENGINE_DB"),c("AMBIENCE_DB"),c("MUSIC_DB"),c("SFX_DB"); ALL=c("ALL_DB") if "const ALL_DB" in src else 0
def ms(f,pitch=1.0,short=False):
    af="apad=pad_dur=1," if short else ""
    if pitch!=1: af="asetrate=44100*%.4f,aresample=44100,"%pitch
    if short and pitch==1: af="apad=pad_dur=1,"
    t=subprocess.run(["ffmpeg","-hide_banner","-nostats","-i",f,"-af","aresample=44100,"+af+"ebur128=framelog=info","-f","null","-"],capture_output=True,text=True).stderr
    if short: return max(float(x) for x in re.findall(r' M:\s*(-?[\d.]+)',t))
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS',t)[-1])
W=lambda w:ALL+wdb.get(w,0)
print("## SONGS"); 
for w in songs:
    for s in songs[w]: l=ms("assets/music/%s.ogg"%s); print("%-11s %-18s %6.1f"%(w,s,l+M+W(w)+songdb.get(s,0)))
print("## ENGINES (at driving speed)")
for k,(kind,p) in eng.items():
    w="toy" if k.startswith("toy") else "jungle" if k in("tuktuk","jeep","jungle_bus","log_truck","jungle_engine") else "industrial" if k.startswith(("steam","traction")) else "hills"
    f=sounds["engine_"+kind][0]; l=ms("assets/sounds/%s.ogg"%f,p*kpitch.get(kind,1)*1.04); print("%-11s %-16s %-12s %6.1f"%(w,k,kind,l+E+kdb.get(kind,0)+keydb.get(k,0)+W(w)))
print("## EFFECTS (loudest moment, mean of the variants)")
for n,fs in sounds.items():
    if n.startswith(("engine_","ambience_")): continue
    v=[ms("assets/sounds/%s.ogg"%f,1,True) for f in fs]; w="toy" if n in("snap_toy","snap_yarn","snap_block","fall_toy") else "jungle" if n in("snap_bamboo","snap_log","snap_rope") else "hills"; print("%-11s %-14s %6.1f"%(w,n,sum(v)/len(v)+level.get(n,0)+X+W(w)))
print("## BACKGROUNDS")
sc=open("world/scenarios.gd").read(); 
wl={}; cur="hills"
for m in re.finditer(r'(const INDUSTRIAL|const TOYS|const HILLS|const JUNGLE)|look = "(\w+)", bend|name = "([^"]+)"|ambience|look = "(\w+)"',sc):
    if m[1]: cur={"const INDUSTRIAL":"industrial","const TOYS":"toy","const HILLS":"hills","const JUNGLE":"jungle"}[m[1]]
    for g in (m[2],m[4]):
        if g and "ambience_"+g in sounds: wl["ambience_"+g]=cur
for n,fs in sounds.items():
    if n.startswith("ambience_"): l=ms("assets/sounds/%s.ogg"%fs[0]); w=wl.get(n,"hills" if n in("ambience_hills","ambience_river") else "?"); print("%-11s %-20s %6.1f"%(w,n,l+A+W(w)+ambdb.get(n[9:],0)))
