"""Static regression for the dynamic button factory. Runtime checks in smoke_test.gd."""
from pathlib import Path
p = Path(__file__).resolve().parents[1]
s = (p / 'medi.gd').read_text().split('func _add_button(', 1)[1].split('\nfunc ', 1)[0]
g = (p / 'campus7.gd').read_text().split('func _size_menu_button(', 1)[1].split('\nfunc ', 1)[0]
for var, name, typ in [('face', 'Face', 'MeshInstance3D'), ('label', 'Text', 'Label3D'), ('hit', 'Hit', 'CollisionShape3D')]:
    assert f'var {var} := {typ}.new()' in s
    assert s.index(f'{var}.name = "{name}"') < s.index(f'body.add_child({var})')
assert s.index('hit.shape = shape') < s.index('body.add_child(hit)')
assert 'b.get_node("Hit") as CollisionShape3D' in g
assert '(hit.shape as BoxShape3D).size' in g
print('Dynamic button factory: Face, Text and Hit names assigned before attaching children; collision shape assigned.')
