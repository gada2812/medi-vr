from pathlib import Path
import re
p = Path(__file__).resolve().parents[1]
s = (p/'MediVR.tscn').read_text()
g = (p/'campus7.gd').read_text()
nodes = {}
for block in re.split(r'(?=\[node )', s)[1:]:
    h = block.splitlines()[0]
    if 'parent="Lighting"' in h:
        name = re.search(r'name="([^"]+)"', h)[1]
        nodes[name] = block
assert len(nodes) == 7
assert sum('type="SpotLight3D"' in v for v in nodes.values()) == 4
assert sum('type="OmniLight3D"' in v for v in nodes.values()) == 3
for name, block in nodes.items():
    x,y,z = map(float,re.search(r'position = Vector3\(([^)]+)\)',block)[1].split(','))
    assert abs(x)<13 and abs(z)<11 and 4<y<5.1
    assert 'shadow_enabled = false' in block
    if name.startswith('Lab'):
        assert 'rotation = Vector3(-1.5707963, 0, 0)' in block
assert 'quality = false' in g and 'quality and not OS.has_feature("android")' in g
assert 'get_node("Sun").shadow_enabled = false' in g
print('7 interior lights: placement, type, downward orientation and balanced-mode shadow settings OK')
