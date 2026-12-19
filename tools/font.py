"""Prepare an OFL font for the game. Usage: python tools/font.py NotoSansSC-VF.ttf"""
from pathlib import Path
import sys
from fontTools import subset
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.ttLib import TTFont

root = Path(__file__).resolve().parents[1] / 'game'
source = TTFont(sys.argv[1])
assert "SIL Open Font License" in source["name"].getDebugName(13)
code = ''.join(p.read_text(encoding="utf-8") for p in root.rglob('*.gd'))
chars = {ord(c) for c in code}
for start, end in [(32, 0x100),(0x2000,0x2060),(0x2190,0x2200),(0x2500,0x2700),(0x3000,0x3040),(0xff00,0xff65)]:
    chars.update(range(start,end))
chars.update(i for i in range(0x4e00,0xa000) if chr(i).encode('gb2312','ignore')[:1] in [bytes([k]) for k in range(176,216)])
options = subset.Options()
options.name_IDs = ['*']
job = subset.Subsetter(options)
job.populate(unicodes=chars)
job.subset(source)
instantiateVariableFont(source, {"wght": 680}, inplace=True)
labels = {1:'Starwick SC',2:'Regular',3:'Starwick SC 1',4:'Starwick SC',6:'StarwickSC-Regular',16:'Starwick SC',17:'Regular'}
for name in source['name'].names:
    if name.nameID in labels:
        name.string = labels[name.nameID].encode(name.getEncoding())
print('Glyphs',len(source.getBestCmap()))
source.save(root / 'fonts' / 'StarwickSC.ttf')
