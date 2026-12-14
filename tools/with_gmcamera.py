"""Adds the GMCamera extension to a COPY of the demo project, to use and test the camera:
    python tools/with_gmcamera.py <copy of this repository> <GMCamera repository>
Only for copies: GMMediaPipe itself does not need GMCamera. The autotest then also checks the native hand-off."""
import os, re, shutil, sys

copy, camera = sys.argv[1:3]
src = os.path.join(camera, "source", "GMCamera_gml")
dst = os.path.join(copy, "source", "GMMediaPipe_gml")
assert os.path.exists(os.path.join(dst, "GMMediaPipe.yyp")), "not a copy of GMMediaPipe: " + dst
parts = ["extensions/GMCamera", "scripts/GMCamera_API", "scripts/GMCamera_tools", "shaders/shd_device_camera"]
lines = []
for p in parts:
    name = p.split("/")[1]
    # the C++ sources are not needed to build the game
    shutil.copytree(os.path.join(src, p), os.path.join(dst, p), dirs_exist_ok=True,
                    ignore=lambda d, names: ["source"] if os.path.basename(d) == "GMCamera" else [])
    yy = os.path.join(dst, p, name + ".yy")
    t = open(yy, encoding="utf-8").read()
    t = re.sub(r'"parent"\s*:\s*\{[^}]*\}', '"parent":{"name":"GMMediaPipe","path":"GMMediaPipe.yyp",}', t, count=1)
    open(yy, "w", encoding="utf-8", newline="\n").write(t)
    lines.append('    {"id":{"name":"%s","path":"%s/%s.yy",},},' % (name, p, name))
yyp = os.path.join(dst, "GMMediaPipe.yyp")
t = open(yyp, encoding="utf-8").read()
new = [l for l in lines if l not in t]
t = t.replace('  "resources":[\n', '  "resources":[\n' + "".join(l + "\n" for l in new), 1)
open(yyp, "w", encoding="utf-8", newline="\n").write(t)
print("added", len(new), "resources")
