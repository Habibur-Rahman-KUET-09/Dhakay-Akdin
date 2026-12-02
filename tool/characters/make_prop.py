"""A thing (a rickshaw, a stall, a cart, a cycle, a boat) for the game from
its AI shape and its cartoon views: no rig, only its size and its paint.

    blender -b --python tool/characters/make_prop.py -- <name> <out dir>

Reads tool/characters/<name>.json ("prop": its real height or length in
metres, faces, texture size) and ref/<name>.ai.glb (the ai3d workflow's
shape, fetched by the characters workflow) with ref/<name>_{front,side,back}.png
(cut_turnaround.py). Writes <out>/<name>.glb and <name>.report.json.

The shape stands on z = 0, its middle on x = y = 0, its front towards -Y
(as the views: front from -Y, the side view showing its left, +X, with
the front towards the picture's left). Each texel takes the colour from
the views that face it and see it (photo_fit.paint, the same as for the
people), the right side from the left view mirrored.
"""
import json
import os
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import photo_fit  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
NAME, OUT = argv[0], argv[1]
SPEC = json.load(open(os.path.join(HERE, NAME + ".json")))
P = SPEC["prop"]
report = {"name": NAME, "errors": []}


class View(photo_fit.Photo):
    """A cut view on white: where the thing is in it, measured here."""

    def __init__(self, path):
        img = bpy.data.images.load(path)
        w, h = img.size
        a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, :3]
        bpy.data.images.remove(img)
        thing = ~(a.min(-1) > 0.94)
        ys = np.nonzero(thing.any(1))[0]
        xs = np.nonzero(thing.any(0))[0]
        self.left, self.right = int(xs[0]), int(xs[-1]) + 1
        data = {"top": int(ys[0]), "bottom": int(ys[-1]) + 1, "height_px": float(ys[-1] + 1 - ys[0]),
                "centre": (xs[0] + xs[-1] + 1) / 2.0, "rows": []}
        super().__init__(path, data)
        self.wpx = float(self.right - self.left)


class PropMapping:
    """Model point -> pixel in a view: each axis scaled so the shape's box
    fills the view's box (the AI's shape and the picture can differ a
    little in proportion)."""

    def __init__(self, size, views):
        self.size = size  # (x width, y depth, z height) in metres
        self.views = views
        self.lm = {"sole": 0.0}
        self.height = size[2]

    def to_px(self, view, p, shift=None):
        ph = self.views[view]
        sx, sy, sz = self.size
        ys = ph.bottom - p[:, 2] / sz * ph.hpx
        if view == "front":
            xs = ph.centre + p[:, 0] / sx * ph.wpx
        elif view == "back":
            xs = ph.centre - p[:, 0] / sx * ph.wpx
        else:
            xs = ph.centre + p[:, 1] / sy * ph.wpx
        return xs, ys


def import_shape(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    for o in bpy.context.view_layer.objects:
        o.select_set(o in meshes)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    obj = meshes[0]
    mw = obj.matrix_world.copy()
    obj.parent = None
    obj.matrix_world = mw
    for o in bpy.context.view_layer.objects:
        o.select_set(o == obj)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in new:
        if o != obj and o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)
    obj.name = NAME
    obj.data.materials.clear()
    return obj


try:
    obj = import_shape(os.path.join(HERE, "ref", SPEC["photos"]["ai_mesh"]))
    me = obj.data
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    lo, hi = co.min(0), co.max(0)
    span = hi - lo
    # Its real size: by height, or by length (front to back).
    k = P["height"] / span[2] if "height" in P else P["length"] / span[1]
    co = (co - np.array([(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]])) * k
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    size = tuple(float(v) for v in span * k)
    report["size_m"] = [round(v, 3) for v in size]
    faces = len(me.polygons)
    target = P.get("faces", 24000)
    if faces > target:
        dec = obj.modifiers.new("fewer", "DECIMATE")
        dec.ratio = target / faces
        dec.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=dec.name)
    for p in me.polygons:
        p.use_smooth = True
    me.update()
    report["faces"] = len(me.polygons)
    views = {}
    for v in ("front", "side", "back"):
        path = os.path.join(HERE, "ref", "%s_%s.png" % (NAME, v))
        if os.path.exists(path):
            views[v] = View(path)
    report["views"] = list(views)
    mapping = PropMapping(size, views)
    # Cartoon views: each part from the view that faces it (no blending).
    photo_fit.VIEW_POWER = float(P.get("view_power", 6.0))
    photo_fit.ensure_uv(obj)
    vis = photo_fit.vertex_visibility(obj)
    report["texels"] = photo_fit.paint(obj, mapping, views, P.get("texture", 1024), None, roughness=P.get("roughness", 0.6),
                                       side_mirror_above=-1e9, visibility=vis)
except Exception as e:
    import traceback
    traceback.print_exc()
    report["errors"].append("make: %r" % e)

try:
    for o in bpy.context.view_layer.objects:
        o.select_set(o.name == NAME)
    glb = os.path.join(OUT, NAME + ".glb")
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_apply=True,
                              export_animations=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=int(P.get("jpeg_quality", 85)))
    report["glb_bytes"] = os.path.getsize(glb)
except Exception as e:
    report["errors"].append("export: %r" % e)
json.dump(report, open(os.path.join(OUT, NAME + ".report.json"), "w"), indent=1)
print("REPORT", json.dumps(report, indent=1))
