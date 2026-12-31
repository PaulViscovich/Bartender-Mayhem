"""Original, hand-designed 32x40 pixel characters. No external sprites."""
from PIL import Image, ImageDraw
from pathlib import Path

W,H=32,40
SKINS=[("#e8b18c","#b46e54","#ffdab2"),("#a96c4c","#6b4036","#d7976f"),("#f1c9a2","#c2866d","#ffe5c4"),("#ba835c","#825344","#e2b28a")]
HAIR=["#54352d","#211d27","#bd8142","#702b45"]
CLOTH=[
    ["#a96f3f","#667e86","#9c5246","#7e9b68"],
    ["#376a8a","#a54852","#3f8a75","#ad8750"],
    ["#9c3a6c","#417d8c","#6951a8","#ab643c"],
    ["#457aa4","#608e9b","#755ba2","#a96b6d"]]
def tone(c, n):
    a=tuple(int(c[i:i+2],16) for i in (1,3,5)); return tuple(min(255,max(0,v+n)) for v in a)
def person(theme,kind,pose,server=False):
    im=Image.new("RGBA",(W,H)); d=ImageDraw.Draw(im)
    skin,shade,hi=SKINS[kind]; hair=HAIR[kind]
    ink="#252033"; cloth="#e9dfc1" if server else CLOTH[theme][kind]
    sh=tone(cloth,-45); mid=tone(cloth,-20); light=tone(cloth,32)
    pants="#293547"; shoe="#141b27"; trim="#b4c9ce"
    if theme==3 and not server:
        skin,shade,hi=[("#8cbf9f","#487d71","#c0e1b4"),("#78afca","#416e93","#b6dff2"),("#c6a1dd","#79568e","#f0cfed"),("#daac78","#956745","#ffdf9d")][kind]
        hair="#31485d"
    # Upright 3/4 silhouette with independently stepped legs.
    step=[-2,2,0,0][pose]
    d.polygon([(9,25),(23,25),(23,30),(21,33),(24+step,36),(23+step,38),(18+step,38),(15,32),(13-step,37),(7-step,37),(7-step,35),(10,31)],fill=ink)
    d.polygon([(10,25),(22,25),(21,30),(18,32),(22+step,36),(18+step,36),(15,30),(13-step,35),(9-step,35),(11,29)],fill=pants)
    d.line([(12,27),(14,31),(11-step,35)],fill="#52647a",width=1)
    d.polygon([(17+step,35),(22+step,35),(25+step,37),(25+step,39),(17+step,39)],fill=shoe)
    d.polygon([(8-step,35),(12-step,35),(14-step,37),(13-step,39),(6-step,39),(6-step,37)],fill=shoe)
    d.point((22+step,37),fill="#78899b");d.point((9-step,37),fill="#78899b")
    # Torso, collar, fabric seams and shoulder shading.
    d.polygon([(10,14),(22,14),(26,19),(25,26),(22,28),(10,28),(7,26),(6,21),(7,17)], fill=ink)
    d.polygon([(11,15),(21,15),(24,18),(23,25),(21,27),(10,26),(8,22),(9,18)],fill=cloth)
    d.polygon([(9,18),(12,17),(11,23),(13,26),(10,26),(8,22)],fill=sh)
    d.line([(15,16),(14,21),(15,25)],fill=light,width=2)
    d.line([(22,18),(22,24),(20,26)],fill=mid,width=1)
    d.line([(11,26),(21,26)],fill=ink,width=1)
    if server:
        d.polygon([(12,17),(15,20),(19,17),(21,26),(12,26)],fill="#1c7777")
        d.line([(13,18),(13,25)],fill="#6bb7a9",width=1)
        d.polygon([(14,15),(16,17),(18,15),(19,18),(13,18)],fill="#2b3546")
        d.point((16,22),fill="#e1bd75")
    elif theme==0:
        d.line([(12,17),(21,25)],fill="#dcb775",width=2)
        d.rectangle((17,25,20,27),fill="#a98650");d.point((18,26),fill="#ffe0a0")
    elif theme==1:
        d.rectangle((15,19,20,22),fill="#ded9c0"); d.line([(17,20),(17,22)],fill=mid,width=1)
    elif theme==2:
        d.line([(12,18),(20,25)],fill="#c1bacd",width=1)
        for x,y in [(12,19),(15,22),(19,25)]:d.point((x,y),fill="#f7d98a")
    else:
        d.rectangle((15,18,20,21),fill="#213b58");d.rectangle((16,19,19,20),fill="#a3e2da");d.line([(21,17),(22,24)],fill="#95bfd5",width=1)
    # Back arm then foreground arm/hand, with pose-specific elbow.
    d.polygon([(8,17),(12,18),(10,25),(7,29),(4,28),(4,25),(6,21)],fill=ink)
    d.polygon([(8,18),(10,19),(8,24),(6,27),(5,26),(6,22)],fill=sh)
    if pose==2: # hand and drinking glass lifted to lips
        arm=[(22,17),(26,18),(29,15),(29,10),(26,9),(24,15),(20,18)]
        hand=(25,9,29,14)
    elif pose==3: # reach to catch / pour
        arm=[(23,17),(26,19),(31,22),(31,26),(27,26),(22,22),(20,19)]
        hand=(27,21,31,25)
    else:
        arm=[(22,17),(26,18),(27,24),(25,29),(21,28),(22,24),(21,20)]
        hand=(22,26,26,30)
    d.polygon(arm,fill=ink);d.line(arm[0:3],fill=light,width=2)
    d.rectangle(hand,fill=shade);d.rectangle((hand[0],hand[1],hand[2]-1,hand[3]-1),fill=skin)
    d.point((hand[0],hand[1]),fill=hi)
    if pose==2:
        d.rectangle((27,9,31,15),fill="#26394e");d.rectangle((28,10,30,14),fill="#deae5c");d.line([(27,9),(31,9)],fill="#eff3d9")
    # Neck and shaded profile with nose, eye and ear. No borrowed game art.
    d.rectangle((13,12,20,16),fill=shade);d.rectangle((14,12,19,15),fill=skin)
    d.polygon([(10,4),(13,2),(20,2),(24,5),(25,8),(28,10),(26,12),(25,15),(22,16),(15,15),(10,13),(9,8)],fill=ink)
    d.polygon([(11,5),(14,3),(20,3),(23,5),(24,8),(26,10),(24,11),(24,14),(21,15),(15,14),(11,12)],fill=skin)
    d.polygon([(11,6),(14,5),(15,9),(13,12),(16,14),(20,14),(20,15),(14,14),(11,12)],fill=shade)
    d.line([(19,5),(22,6),(22,8)],fill=hi,width=2)
    d.point((24,10),fill=hi);d.line([(23,12),(25,12)],fill="#75454b")
    d.rectangle((20,8,22,9),fill="#f4e2d3"); d.point((22,9),fill="#292638")
    d.line([(19,7),(22,7)],fill=tone(hair,-8),width=1)
    d.rectangle((13,9,15,11),fill=shade);d.point((14,10),fill=hi)
    d.polygon([(10,4),(13,2),(20,2),(24,4),(23,6),(17,5),(15,7),(13,7),(12,11),(10,10)],fill=hair)
    d.line([(12,4),(16,3),(21,4)],fill=tone(hair,33),width=1)
    if kind==1: d.line([(12,4),(13,7)],fill=tone(hair,25))
    if theme==0 and not server:
        d.polygon([(11,2),(14,0),(19,0),(21,3),(25,3),(27,5),(8,5),(8,3)],fill="#3e2c31")
        d.line([(13,1),(19,1),(20,3)],fill="#b99462");d.line([(9,4),(25,4)],fill="#d5ac72")
    if theme==1 and not server:
        d.polygon([(10,3),(14,1),(21,2),(26,5),(25,6),(13,5),(10,6)],fill=cloth)
        d.line([(13,3),(22,4),(25,5)],fill=light)
    if theme==2 and not server:
        d.polygon([(13,3),(14,0),(16,2),(18,0),(20,3),(20,5),(13,5)],fill=["#cb6c93","#5fada0","#ceb55e","#967fce"][kind])
    if theme==3 and not server:
        d.line([(17,7),(24,8),(24,10),(18,9)],fill="#73d6db",width=2)
        d.point((23,8),fill="#dbffe9")
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if server else im
# 4 themes * 4 patrons, and four poses per character. Each row a unique patron.
atlas=Image.new("RGBA",(W*4,H*17))
for theme in range(4):
    for kind in range(4):
        for pose in range(4):
            atlas.paste(person(theme,kind,pose), (pose*W,(theme*4+kind)*H))
for pose in range(4):atlas.paste(person(0,0,pose,True),(pose*W,16*H))
out=Path(__file__).resolve().parent.parent/"godot/assets/retro_characters.png"
atlas.save(out,optimize=True)
