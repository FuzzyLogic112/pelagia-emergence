from fontTools import subset
from pathlib import Path
f=subset.load_font('../output/godot48/font.ttf',subset.Options())
s=subset.Subsetter()
s.populate(text=''.join(p.read_text(encoding='utf-8') for p in Path('game').glob('*.gd'))+''.join(map(chr,range(32,127)))+'×℃·→＋−…')
s.subset(f)
from fontTools.varLib.instancer import instantiateVariableFont
instantiateVariableFont(f,{'wght':515},inplace=True)
f.save("game/sea.ttf")
serif=Path('../output/godot48/serif.ttf')
if serif.exists():
    f=subset.load_font(str(serif),subset.Options())
    s=subset.Subsetter()
    s.populate(text=''.join(p.read_text(encoding='utf-8') for p in Path('game').glob('*.gd'))+''.join(map(chr,range(32,127))))
    s.subset(f)
    instantiateVariableFont(f,{'wght':650},inplace=True)
    f.save('game/crown.ttf')
