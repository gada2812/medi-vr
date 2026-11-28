"""Static geometric checks for the 6.2 layout. No Godot runtime required."""
from pathlib import Path
import re, math, struct
p=Path(__file__).resolve().parents[1]; s=(p/'MediVR.tscn').read_text(); g=(p/'medi.gd').read_text()
resources={}; nodes={}; external={}
for b in re.split(r'(?=\[(?:node|sub_resource|ext_resource) )',s):
 h=b.splitlines()[0] if b else ''
 if h.startswith('[sub_resource'): resources[re.search(r'id="([^"]+)"',h)[1]]=b
 elif h.startswith('[ext_resource'): external[re.search(r'id="([^"]+)"',h)[1]]=re.search(r'path="res://([^"]+)"',h)[1]
 elif h.startswith('[node'):
  m=re.search(r'parent="([^"]+)"',h)
  if m:nodes[(m[1],re.search(r'name="([^"]+)"',h)[1])]=b

def vec(b,k):
 m=re.search(r'^'+k+r' = Vector[23]\(([^)]+)\)',b,re.M)
 return tuple(map(float,m[1].split(','))) if m else None

def mesh(b): return resources[re.search(r'mesh = SubResource\("([^"]+)"\)',b)[1]]
def size(b):return vec(mesh(b),'size')
def pos(parent,name):return vec(nodes[parent,name],'position')
def approx(a,b):return abs(a-b)<0.0001
# Verify aspect ratio for all textured display quads (including 4 headers and logo).
count=0
for (parent,name),b in nodes.items():
 if not re.search(r'(?:Screen\d|ScopeDisplay|LearningBoardDisplay|MonitorDisplay|M5Header|SchoolLogo)',name):continue
 m=mesh(b); mat_id=re.search(r'material_override = SubResource\("([^"]+)"\)',b)[1];mat=resources[mat_id]
 tex=re.search(r'albedo_texture = ExtResource\("([^"]+)"\)',mat)
 if not tex:continue
 assert 'type="QuadMesh"' in m,(parent,name)
 w,h=vec(m,'size'); path=p/external[tex[1]]; data=path.read_bytes(); iw,ih=struct.unpack('>II',data[16:24]);assert abs(w/h-iw/ih)<.003,(name,w/h,iw/ih); count+=1
print('Aspect ratios verified:',count)
# Frames and screens on the same optical axis, with proper surface separation.
for j in range(2):
 a=pos('Informatica',f'Monitor{j}');b=pos('Informatica',f'Screen{j}');assert a[:2]==b[:2];assert b[2]>a[2]+size(nodes['Informatica',f'Monitor{j}'])[2]/2
for par,frame,display in [('Informatica','V6CodeMonitor73','V6CodeMonitorDisplay74'),('Elettronica','V6ScopeMonitor98','V6ScopeMonitorDisplay99'),('Grafica','V6DesignMonitor122','V6DesignMonitorDisplay123'),('Chimica','V6MicroscopyMonitor137','V6MicroscopyMonitorDisplay138')]+[(par,f'V6LearningBoard{1+18*j}',f'V6LearningBoardDisplay{2+18*j}') for j,par in enumerate(['Informatica','Elettronica','Grafica','Chimica'])]:
 a,b=pos(par,frame),pos(par,display);assert a[1:]==b[1:],(par,frame);assert b[0]<a[0]-size(nodes[par,frame])[2]/2;f=size(nodes[par,frame]);d=size(nodes[par,display]);assert d[0]<f[0] and d[1]<f[1]
print('Front and side display alignment: OK')
# Central wall furniture stays clear of side partitions at x=+/-2.67.
for (par,name),b in nodes.items():
 if par!='Architecture' or not name.startswith(('M5Notice','M5Bench')) or 'type="MeshInstance3D"' not in b:continue
 x,y,z=vec(b,'position');w,h,d=size(b); scale=vec(b,'scale') or (1,1,1);assert abs(x)+w*scale[0]/2<2.67,(name,x,w)
for a,b in [(134,141),(135,142),(136,143)]:
 q,r=pos('Architecture',('SchoolLogo' if a==134 else 'SchoolName' if a==135 else 'SchoolTag')+str(a)),pos('Architecture',('SchoolLogo' if a==134 else 'SchoolName' if a==135 else 'SchoolTag')+str(b));assert q[:2]==r[:2] and approx(q[2],-r[2])
print('Symmetric wall and furniture clearance: OK')
# Poster bands: radius and maximum runtime glyph heights cannot intersect.
center=pos('Grafica','Poster');circle=pos('Grafica','PosterCircle');title=pos('Grafica','PosterText');foot=pos('Grafica','PosterFoot'); assert center[0]==circle[0]==title[0]==foot[0]
r=float(re.search(r'^top_radius = (.*)',mesh(nodes['Grafica','PosterCircle']),re.M)[1]);assert circle[1]-r>title[1]+.49/2;assert title[1]-.49/2>foot[1]+.12/2
assert circle[1]+r<center[1]+size(nodes['Grafica','Poster'])[1]/2
assert foot[1]-.12/2>center[1]-size(nodes['Grafica','Poster'])[1]/2
print('Poster title, circle and footer: no intersecting bands')
# Task panel text bands and button rows fit, independently of glyph width.
for par in ['Informatica','Elettronica','Grafica','Chimica']:
 panel=pos(par,'ControlPanel');w,h,d=size(nodes[par,'ControlPanel']); a,b,c=[pos(par,n) for n in ['CampusProgress','TaskLabel','Status']];assert a[0]==b[0]==c[0]==panel[0]
 assert a[1]+.17/2<panel[1]+h/2 and a[1]-.17/2>b[1]+.20/2 and b[1]-.20/2>c[1]+.32/2 and c[1]-.32/2>1.4+.34/2
 assert 'visible = false' in nodes[par,'Description']
print('All 4 task panels: centered, non-overlapping bands')
