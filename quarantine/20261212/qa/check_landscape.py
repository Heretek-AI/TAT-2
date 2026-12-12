import json
import sys
from pathlib import Path

src = Path("extracted/json/Maps/Guildhall/Guildhall_Landscape.json")
if not src.is_file():
    print("CHECK_LANDSCAPE FAIL: missing %s" % src, file=sys.stderr)
    sys.exit(1)
d = json.loads(src.read_text(encoding="utf-8"))
if not isinstance(d, list):
    print("CHECK_LANDSCAPE FAIL: unexpected JSON shape", file=sys.stderr)
    sys.exit(1)
for obj in d:
    name = obj.get("Name", "")
    if "LandscapeComponent_11" in name:
        props = obj.get("Properties", {})
        print("Name:", name, "Class:", obj.get("Class"))
        print("Outer:", obj.get("Outer"))
        print("WeightmapTextures:")
        for wt in props.get("WeightmapTextures", []):
            print("  ", wt.get("ObjectName"), "->", wt.get("ObjectPath"))
        print("WeightmapLayerAllocations:")
        for a in props.get("WeightmapLayerAllocations", []):
            li = (a.get("LayerInfo") or {}).get("ObjectName", "")
            print(
                "  layer=",
                li,
                "tex=",
                a.get("WeightmapTextureIndex"),
                "ch=",
                a.get("WeightmapTextureChannel"),
            )
        print("WeightmapScaleBias:", props.get("WeightmapScaleBias"))
        print()
