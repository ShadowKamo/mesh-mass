import sys, json, traceback
import cadquery as cq

try:
    shape = cq.importers.importStep(sys.argv[1])
    solids = [s for obj in shape.vals() for s in obj.Solids()]
    if not solids:
        raise ValueError("STEP contains no closed solids.")
    rows = [dict(name="Solid "+str(i+1), volume=s.Volume(),
                 faces=len(s.Faces()), boundary=0, nonmanifold=int(not s.isValid()),
                 winding=0) for i,s in enumerate(solids)]
    result = dict(objects=rows, total=sum(r["volume"] for r in rows),
                  scene_meters_per_unit=0.001, scene_unit_system="CAD_MM")
except Exception:
    result = dict(error=traceback.format_exc())
with open(sys.argv[2], "w", encoding="utf-8") as f:
    json.dump(result, f, allow_nan=False)
