from pathlib import Path
import re, math
p=Path(__file__).resolve().parents[1]
s=(p/'MediVR.tscn').read_text(); g=(p/'campus7.gd').read_text()
for i in range(4):
    b=re.search(r'\[node name="M5Path%d"[^\n]*\]([^\[]+)'%i,s)[1]
    x,y,z=map(float,re.search(r'position = Vector3\(([^)]+)\)',b)[1].split(','))
    r=float(re.search(r'rotation = Vector3\(0, ([^,]+), 0\)',b)[1])
    w,_,l=map(float,re.search(r'id="V7Path%d"\]\nsize = Vector3\(([^)]+)\)'%i,s)[1].split(','))
    u=x*math.cos(r)-z*math.sin(r); v=x*math.sin(r)+z*math.cos(r)
    clearance=math.hypot(max(abs(u)-w/2,0),max(abs(v)-l/2,0))-1.88
    assert clearance>0.30, (i,clearance)
    print(f'Path {i+1}: gap from spawn {clearance:.2f} m')
assert 'if not game.vr or menu_open or not comfort:' in g
assert 'radial_segments = 96' in g
print('Desktop teleport marker hidden; spawn disc uses 96 radial segments.')
