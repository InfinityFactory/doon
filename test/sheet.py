# Puts the pictures of run.mjs in one image. usage: sheet.py <out.png> <columns> <pictures.ppm...>
# Copyright (c) 2026 Infinity Factory. SPDX-License-Identifier: GPL-3.0-only. More in LICENSING.md
import sys
from PIL import Image
n=int(sys.argv[2]);q=[Image.open(f) for f in sys.argv[3:]];o=Image.new('RGB',(n*264,-(-len(q)//n)*200),(60,60,60))
for i,p in enumerate(q): o.paste(p.crop((0,10,256,202)),(i%n*264+4,i//n*200+4))
o=o.resize((o.width*3//2,o.height*3//2),0) if o.width<700 else o
o.save(sys.argv[1])
