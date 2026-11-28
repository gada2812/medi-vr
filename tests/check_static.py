import re,math,pathlib
from collections import Counter
p=pathlib.Path('.');s=(p/'MediVR.tscn').read_text();script=(p/'medi.gd').read_text()
res={};ext={}
for a in re.split(r'(?=\[(?:sub_resource|ext_resource|node) )',s):
 h=a.splitlines()[0] if a else ''
 m=re.match(r'\[(sub_resource|ext_resource) .*id="([^"]+)"\]',h)
 if m:
  d=res if m[1]=='sub_resource' else ext; assert m[2] not in d,m[2];d[m[2]]=a
for id in re.findall(r'SubResource\("([^"]+)"\)',s):assert id in res,id
for id in re.findall(r'ExtResource\("([^"]+)"\)',s):assert id in ext,id
for fp in re.findall(r'path="res://([^"]+)"',s):assert (p/fp).is_file(),fp
nodes={}
for c in re.split(r'(?=\[node )',s)[1:]:
 h=c.splitlines()[0]; n=re.search(r'name="([^"]+)"',h)[1]; parent=re.search(r'parent="([^"]+)"',h)
 if not parent: continue
 parent=parent[1];path=n if parent=='.' else parent+'/'+n
 assert path not in nodes,path
 if parent!='.':assert parent in nodes,parent
 nodes[path]=c
for path in re.findall(r'\$([A-Za-z0-9_/]+)',script):assert path in nodes,path
assert len(res)+len(ext)+1==int(re.search(r'load_steps=(\d+)',s)[1])
print('Scene nodes',len(nodes)+1,'resources',len(res),'external',len(ext),'all references and parents OK')
# Mirror the physical footprint algorithm for each lab in local coordinates.
def vec(c,key):
 m=re.search(r'^'+key+r' = Vector3\(([^)]+)\)',c,re.M);return tuple(map(float,m[1].split(','))) if m else (0,0,0)
for lab in ['Informatica','Elettronica','Grafica','Chimica']:
 rects=[]
 for path,c in nodes.items():
  if path.count('/')!=1 or not path.startswith(lab+'/'):continue
  n=path.split('/')[1]
  if not ('type="MeshInstance3D"' in c.splitlines()[0] and (n in ['Desk','Wall','ControlPanel','M5SideL','M5SideR','M5FrontL','M5FrontR','M5SideCabL','M5SideCabR','M5PostL','M5PostR'] or n.startswith('StoolSeat') or n.startswith('TripodLeg') or n.startswith('Cabinet') and not n.startswith('CabinetHandle'))):continue
  x,y,z=vec(c,'position'); r=res[re.search(r'mesh = SubResource\("([^"]+)"\)',c)[1]]; w,h,d=vec(r,'size')
  if not w:
   m=re.search(r'(?:radius|top_radius) = ([0-9.]+)',r);w=d=2*float(m[1]) if m else .4
  rects.append((x-w/2-.25,z-d/2-.25,x+w/2+.25,z+d/2+.25,n))
 def free(x,z):return not any(a<=x<b and c<=z<d for a,c,b,d,n in rects)
 assert all(free(0,z/100) for z in range(260,531)),lab
 assert free(1.25,2.65),lab
 assert not free(4.23,2),lab
 assert not free(-1.72,.12),lab
 print(lab,'open entrance, safe destination, side/desk blocked: OK')
assert vec(res['R4'],'size')==(26,.24,22)
print('Floor shape 26 x 22: OK')
