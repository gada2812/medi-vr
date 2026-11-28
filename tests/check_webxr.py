from pathlib import Path
p=Path(__file__).resolve().parents[1]
s=(p/'medi.gd').read_text(); c=(p/'campus7.gd').read_text(); e=(p/'export_presets.cfg').read_text()
for sig in ['session_supported','session_started','session_ended','session_failed']:
    assert f'webxr.{sig}.connect(' in s
assert 'web_button.pressed.connect(_start_webxr)' in s
assert 'webxr.initialize()' in s and 'webxr.required_features = "local-floor"' in s
assert 'left.pose = &"aim"' in s and 'right.pose = &"aim"' in s
assert s.count('get_vector2("thumbstick" if OS.has_feature("web") else "primary")')==2
assert 'is_button_pressed("ax_button" if OS.has_feature("web") else "passport")' in c
assert 'name="WebXR"' in e and 'variant/thread_support=false' in e
assert 'name="Meta Quest 3 (OpenXR)"' in e
print('WebXR signal connections, input mapping and export preset: static checks OK.')
