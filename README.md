Mesh Mass — Windows
===================

Extract the entire folder. Double-click MeshMass.cmd, then drop a model into the
window or click Browse. Alternatively, drop the file directly onto MeshMass.cmd.

Requires Blender (tested with Blender 5.2.2). No additional Python packages.
Supports BLEND, OBJ, STL, PLY, FBX, GLB and GLTF. Blender runs in the background.
Your original input file is not edited or saved.

Dark mode is on by default. Use the Dark checkbox to switch to light mode.

Choose the correct input unit. OBJ, STL and PLY do not define a reliable physical
scale, so choose metres, centimetres, millimetres, inches or feet explicitly.
BLEND uses the scene's scale if set; GLTF/GLB and FBX use the import scale.
Select a material preset or edit density (g/cm3) to estimate mass.
Preset densities are approximate reference values, not grade-specific guarantees.

The tool measures evaluated mesh objects in the active scene, including hidden
objects, with object/world transformations and modifiers applied. Total volume
is the sum of each mesh object's enclosed volume, not a Boolean union.
Overlapping parts can be double-counted. Self-intersection is not tested.
Open edges, other nonmanifold edges and inconsistent adjacent face winding
mark the mass estimate as provisional. Properly modeled cavities can reduce enclosed volume;
unmodeled voids, fill ratios and hollow interiors are not inferred.
For mixed materials, use separate files or calculate each part independently.
Results are estimates of solid material mass, not certified measurements.

Scalar density references:
Western Australia SCSA Engineering Studies Data Book (2025):
https://senior-secondary.scsa.wa.edu.au/__data/assets/pdf_file/0006/1157568/2025-EST-DataBook.PDF
Other presets use rounded, typical engineering values.



STEP/STP: install Python 3.12, run py -3.12 -m venv .venv then .venv\Scripts\python.exe -m pip install cadquery. Alternatively set MESH_MASS_CAD_PYTHON to an existing CadQuery Python executable. CAD volumes use millimetres; overlapping solids are summed.
