from PIL import Image,ImageDraw
from pathlib import Path
im=Image.new('RGB',(512,512),'#321811')
d=ImageDraw.Draw(im)
d.ellipse((42,42,470,470),fill='#96371e',outline='#edbd68',width=10)
d.ellipse((63,63,449,449),fill='#431c16',outline='#edbd68',width=3)
for i in (-1,1):
    d.polygon([(256+i*x,y) for x,y in [(0,97),(145,355),(92,355),(0,186)]],fill='#fbd080')
    d.polygon([(256+i*x,y) for x,y in [(0,371),(74,256),(43,256),(0,309)]],fill='#e88542')
d.polygon([(256,214),(279,247),(256,280),(233,247)],fill='#ffe6ad')
im.save(Path(__file__).resolve().parents[1]/'jeu/art/embleme.png')
