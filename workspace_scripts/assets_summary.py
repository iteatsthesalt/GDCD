import json, os
d = json.load(open('/home/claude/ashroot/data/assets.json'))
print("CHARS")
for k, v in d['chars'].items():
    p = '/home/claude/ashroot/' + v['path'].replace('res://', '')
    mb = os.path.getsize(p) / 1e6 if os.path.exists(p) else -1
    print(f"  {k:18s} h={v.get('height')} kit={v.get('kit')} tris={v.get('tris')} skel={v.get('skeleton')} {mb:.0f}MB anims={','.join(v.get('anims', {}).keys())}")
print("PROPS")
for k, v in d['props'].items():
    b = v['aabb']
    s = [round(b[3] - b[0], 2), round(b[4] - b[1], 2), round(b[5] - b[2], 2)]
    p = '/home/claude/ashroot/' + v['path'].replace('res://', '')
    mb = os.path.getsize(p) / 1e6 if os.path.exists(p) else -1
    print(f"  {k:24s} size={s} tris={v.get('tris')} {mb:.0f}MB")
print("TEXTURES")
for k, v in d['textures'].items():
    print(f"  {k:28s} {v}")
