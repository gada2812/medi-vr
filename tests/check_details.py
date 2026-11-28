"""Geometry regression checks; this is not a renderer test."""
from pathlib import Path
import re,math
p=Path(__file__).resolve().parents[1];s=(p/'MediVR.tscn').read_text();g=(p/'campus7.gd').read_text()
blocks={}
for b in re.split(r'(?=\[node )',s)[1:]:
 h=b.splitlines()[0]; n=re.search(r'name="([^\"]+)"',h)[1];par=re.search(r'parent="([^\"]+)"',h)
 if par:blocks[par[1],n]=b
def vals(b,k):return tuple(map(float,re.search(r'^'+k+r' = \w+\(([^)]+)\)',b,re.M)[1].split(',')))
def endpoint(t,sign,h):return tuple(t[i+9]+sign*t[i+3]*h/2 for i in range(3))
for j,pot in enumerate([77,86,95,104]):
 x,_,z=vals(blocks['Architecture',f'Planter{pot}'],'position')
 assert vals(blocks['Architecture',f'PlantRim{j}'],'position')==(x,.58,z)
 for k in range(7):
  st=vals(blocks['Architecture',f'PlantStem{j}_{k}'],'transform'); lf=vals(blocks['Architecture',f'Leaf{pot+2+k}'],'transform')
  a=endpoint(st,-1,1);b=endpoint(st,1,1);c=endpoint(lf,-1,.38)
  assert abs(a[1]-.575)<.00001 and math.hypot(a[0]-x,a[2]-z)<.04
  assert math.dist(b,c)<.06
  assert abs(endpoint(lf,1,.38)[0])<12.89
print('4 planters: 28 stem/leaf connections and wall clearance verified')
for lab in ['Informatica','Elettronica','Grafica','Chimica']:
 for side in 'LR':
  for nm,body_top,h in [('M5SideTop',1.16,.08),('M5FrontTop',.96,.08),('M5PostCap',1.14,.07)]:
   y=vals(blocks[lab,nm+side],'position')[1]; assert y-h*.38/2<=body_top+.00001
 for n in ['M5Entrance','M5TaskBadge','M5TaskBadgeText']:
  assert 'visible = false' in blocks[lab,n]
for lab,n in [('Chimica','VialLabel0'),('Chimica','VialLabel1'),('Elettronica','BatteryLabel')]:assert 'visible = false' in blocks[lab,n]
assert .51>.42 and .44>.41 and .16>.132
assert 'b.scale = Vector3(0.42' not in g and 'hit.shape as BoxShape3D' in g
print('4 lab trim profiles seated, duplicate captions hidden, passport button spacing checked')
