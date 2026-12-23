from PIL import Image, ImageDraw
import os, json, glob
S=1024
im=Image.new('RGB',(S,S),'#fff8e9')
d=ImageDraw.Draw(im)
def oval(x,y,w,h,c):
 d.ellipse((x,y,x+w,y+h),fill=c)
def line(x,y,a,b,c,w):
 d.line((x,y,a,b),fill=c,width=w)
 r=w//2
 for xx,yy in [(x,y),(a,b)]: d.ellipse((xx-r,yy-r,xx+r,yy+r),fill=c)
gold='#e9ad38'; dark='#71451f'; cream='#ffe4ad'; pink='#ffc7ba'
# Draw the same golden pig mascot, centered with safe margins.
scale=3.5
ox=92; oy=70
def o(x,y,w,h,c): oval(ox+x*scale,oy+y*scale,w*scale,h*scale,c)
def l(x,y,a,b,c,w): line(ox+x*scale,oy+y*scale,ox+a*scale,oy+b*scale,c,int(w*scale))
o(48,216,144,12,'#e8d9b7')
o(66,186,38,30,gold); o(136,186,38,30,gold)
o(55,102,130,104,gold); o(63,107,114,90,cream)
o(64,65,34,44,gold); o(142,65,34,44,gold)
o(71,73,20,27,pink); o(149,73,20,27,pink)
o(62,80,116,94,gold); o(68,84,104,83,cream)
o(83,105,12,16,dark); o(145,105,12,16,dark)
o(85,106,4,5,'white'); o(147,106,4,5,'white')
o(96,125,48,28,gold); o(100,127,40,22,pink)
o(108,134,6,6,dark); o(126,134,6,6,dark)
l(70,143,49,88,gold,15); l(170,143,191,88,gold,15)
l(35,79,205,79,dark,8); l(35,77,205,77,gold,4)
for x in [25,183]:
 o(x,38,32,37,gold); o(x+4,41,24,29,cream)
 l(x+9,37,x+23,37,dark,4)
o(42,77,17,16,cream); o(181,77,17,16,cream)
for path in glob.glob('android/app/src/main/res/mipmap-*/ic_launcher.png'):
 size=Image.open(path).size
 im.resize(size,Image.Resampling.LANCZOS).save(path)
p='ios/Runner/Assets.xcassets/AppIcon.appiconset'
if os.path.exists(p):
 for entry in json.load(open(p+'/Contents.json'))['images']:
  if 'filename' not in entry: continue
  size=entry.get('size','').split('x')
  if len(size)!=2: continue
  factor=float(entry.get('scale','1x').replace('x',''))
  wh=(round(float(size[0])*factor),round(float(size[1])*factor))
  im.resize(wh,Image.Resampling.LANCZOS).save(p+'/'+entry['filename'])
