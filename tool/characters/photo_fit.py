"""Dresses and paints a MakeHuman body from three photos of the person
(front, side facing left, back, on white; measured by photo_measure.py):

1. the arms are posed down as in the photos and that pose made the rest pose;
2. the clothes are made to the photos' outline (the lungi's width and depth
   at each height, the shirt's hem and sleeve ends, the gamchha's strips
   front and back), the body under them taken away;
3. every texel of every mesh is painted from the photos: where it is on the
   person, seen from the front, the back or the side (weighted by which way
   the surface faces; a photo's white background is never used), mapped by
   landmarks (soles, chin, mouth, eyes, top of the head) so the face falls
   on the face.

Blender is Z up, the body faces -Y, his left is +X. Photo fractions: 0 at
the soles, 1 at the top of the head."""
import math
import os

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

import clothes


# --- Photos ---------------------------------------------------------------------------


class Photo:
    def __init__(self, path, view_data):
        img = bpy.data.images.load(path)
        w, h = img.size
        px = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)[::-1, :, :3]
        bpy.data.images.remove(img)
        self.px = px
        self.w, self.h = w, h
        self.top = view_data["top"]
        self.bottom = view_data["bottom"]
        self.hpx = view_data["height_px"]
        self.centre = view_data["centre"]
        self.rows = view_data["rows"]
        mx = px.max(-1)
        mn = px.min(-1)
        self.background = Photo.outside(px)
        self._nearest()

    @staticmethod
    def outside(px):
        """The white round the person: pure white reached from the picture's
        edge (and the near-white fringe along it), not every light pixel. A
        white vest or shirt inside the outline is the person's: taken as
        background it came out as grey and smeared patches."""
        mx = px.max(-1)
        mn = px.min(-1)
        light = (mx > 0.86) & ((mx - mn) / (mx + 1e-6) < 0.12)
        white = mn > 0.975
        bg = np.zeros_like(white)
        bg[0, :], bg[-1, :], bg[:, 0], bg[:, -1] = white[0, :], white[-1, :], white[:, 0], white[:, -1]

        def grow(m):
            g = m.copy()
            g[1:] |= m[:-1]
            g[:-1] |= m[1:]
            g[:, 1:] |= m[:, :-1]
            g[:, :-1] |= m[:, 1:]
            return g

        for _ in range(8000):
            nxt = grow(bg) & white
            if np.array_equal(nxt, bg):
                break
            bg = nxt
        for _ in range(3):
            bg = grow(bg) & light
        return bg

    def _nearest(self, reach=40):
        """For each background pixel near the person, the nearest person
        pixel (a model a little wider than the photo then takes the cloth's
        colour at its edge, not the white)."""
        h, w = self.background.shape
        person = ~self.background
        # Not the very edge (half white): a few pixels in.
        for _ in range(5):
            person = person & np.roll(person, 1, 0) & np.roll(person, -1, 0) & np.roll(person, 1, 1) & np.roll(person, -1, 1)
        ny, nx = np.mgrid[0:h, 0:w]
        ny = np.where(person, ny, -10 ** 6).astype(np.int32)
        nx = np.where(person, nx, -10 ** 6).astype(np.int32)
        yy, xx = np.mgrid[0:h, 0:w]
        for _ in range(reach):
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                cy = np.roll(ny, dy, 0) if dy else ny
                cx = np.roll(nx, dy, 0) if dy else nx
                if dx:
                    cy = np.roll(cy, dx, 1)
                    cx = np.roll(cx, dx, 1)
                d_new = (cy - yy) ** 2 + (cx - xx) ** 2
                d_old = (ny - yy) ** 2 + (nx - xx) ** 2
                better = d_new < d_old
                ny = np.where(better, cy, ny)
                nx = np.where(better, cx, nx)
        dist2 = (ny - yy) ** 2 + (nx - xx) ** 2
        self.solid = person
        self.near_ok = dist2 <= reach * reach
        self.near_y = np.clip(ny, 0, h - 1)
        self.near_x = np.clip(nx, 0, w - 1)

    def y_of(self, f):
        return self.bottom - f * self.hpx

    def f_of_px(self, y):
        return (self.bottom - y) / self.hpx

    def sample(self, xs, ys):
        """Colours at pixel positions (arrays), and whether each is on the
        person (not the white background, inside the picture)."""
        xi = np.clip(np.round(xs).astype(int), 0, self.w - 1)
        yi = np.clip(np.round(ys).astype(int), 0, self.h - 1)
        inside = (xs >= 0) & (xs < self.w) & (ys >= 0) & (ys < self.h)
        on = self.solid[yi, xi]
        # Just off the person (or on its pale edge): the nearest solid part
        # of the person instead.
        near = ~on & self.near_ok[yi, xi]
        sy = np.where(near, self.near_y[yi, xi], yi)
        sx = np.where(near, self.near_x[yi, xi], xi)
        ok = inside & (on | near)
        return self.px[sy, sx], ok

    def row(self, f):
        i = int(round(min(max(f, 0.0), 1.0) * (len(self.rows) - 1)))
        return self.rows[i]


class FacePhoto(Photo):
    """A close-up of his face (head and shoulders on white): only its own
    marks place it, see face_views."""

    def __init__(self, path):
        super().__init__(path, {"top": 0, "bottom": 0, "height_px": 1, "centre": 0, "rows": []})


def face_views(alm, spec, folder):
    """The close-ups of his face, each with how a model point lands on it:
    heights by its eyes and chin against the model's, across by the head's
    width at the eyes (front) or its depth from the tip of the nose to the
    back of the head (side). [(kind, photo, to_px)]."""
    out = []
    if not {"eyes", "chin"} <= set(alm):
        return out
    span = alm["eyes"] - alm["chin"]
    f = spec.get("front")
    if f and "ear_x" in alm:
        ph = FacePhoto(os.path.join(folder, f["file"]))
        ky = (f["chin"] - f["eyes"]) / span
        ex0, ex1 = alm["ear_x"]
        kx = (f["ears"][1] - f["ears"][0]) / max(1e-6, ex1 - ex0)
        mid = (f["ears"][0] + f["ears"][1]) / 2.0

        def front(p, ky=ky, kx=kx, mid=mid, eyes=f["eyes"], ex=(ex0 + ex1) / 2.0):
            return mid + (p[:, 0] - ex) * kx, eyes + (alm["eyes"] - p[:, 2]) * ky
        out.append(("front", ph, front))
    sd = spec.get("side")
    if sd and "head_y" in alm:
        ph = FacePhoto(os.path.join(folder, sd["file"]))
        ky = (sd["chin"] - sd["eyes"]) / span
        hy0, hy1 = alm["head_y"]
        kx = (sd["nose_back"][1] - sd["nose_back"][0]) / max(1e-6, hy1 - hy0)

        def side(p, ky=ky, kx=kx, eyes=sd["eyes"], nose=sd["nose_back"][0], hy0=hy0):
            return nose + (p[:, 1] - hy0) * kx, eyes + (alm["eyes"] - p[:, 2]) * ky
        out.append(("side", ph, side))
    return out


def head_face_views(head, spec, folder):
    """The close-ups placed on a head the AI made from those very photos:
    by outlines, not by marks. Front: the top of the hair and the widest
    span ear to ear (the photo's and the head's) set the scale and the
    place. Side: the top of the hair, the tip of the nose and the back of
    the head at its height. [(kind, photo, to_px)]."""
    c = np.empty(len(head.data.vertices) * 3)
    head.data.vertices.foreach_get("co", c)
    c = c.reshape(-1, 3)
    top = c[:, 2].max()
    mid = c[(np.abs(c[:, 0]) < 0.03) & (c[:, 2] > top - 0.2)]
    nose = mid[np.argmin(mid[:, 1])]
    out = []
    f = spec.get("front")
    if f:
        ph = FacePhoto(os.path.join(folder, f["file"]))
        rows = np.nonzero((~ph.background).any(1))[0]
        p_top = rows.min()
        best = (0, 0, 0)
        lo = int(f.get("eyes", ph.h * 0.3))
        hi = int(f.get("nose", ph.h * 0.42))
        for y in range(lo, hi + 1):
            xs = np.nonzero(~ph.background[y])[0]
            if len(xs) and xs.max() - xs.min() > best[0]:
                best = (xs.max() - xs.min(), xs.min(), xs.max())
        # The same span on the head: from the nose up to the eyes.
        eyes_up = (f["nose"] - f["eyes"]) / max(1.0, best[0]) * 0.18 if "eyes" in f and "nose" in f else 0.04
        band = c[(c[:, 2] > nose[2]) & (c[:, 2] < nose[2] + eyes_up) & (np.abs(c[:, 0]) < 0.14)]
        b0, b1 = band[:, 0].min(), band[:, 0].max()
        k = best[0] / max(1e-6, b1 - b0)
        cx, bx = (best[1] + best[2]) / 2.0, (b0 + b1) / 2.0

        # Up and down by the tip of the nose (the AI's hair is not quite
        # as tall as the photo's, so its top would set the face too low).
        nose_row = f.get("nose", p_top + (top - nose[2]) * k)

        def front(p, k=k, cx=cx, bx=bx, nose_row=nose_row, nz=nose[2]):
            return cx + (p[:, 0] - bx) * k, nose_row + (nz - p[:, 2]) * k
        out.append(("front", ph, front))
    sd = spec.get("side")
    if sd:
        ph = FacePhoto(os.path.join(folder, sd["file"]))
        rows = np.nonzero((~ph.background).any(1))[0]
        p_top = rows.min()
        # The nose: the furthest left point between a quarter and a half way down.
        best = (ph.w, 0, 0)
        for y in range(int(ph.h * 0.3), int(ph.h * 0.55)):
            xs = np.nonzero(~ph.background[y])[0]
            if len(xs) and xs.min() < best[0]:
                best = (xs.min(), y, xs.max())
        at_nose = c[(np.abs(c[:, 2] - nose[2]) < 0.008) & (np.abs(c[:, 0]) < 0.1)]
        y0, y1 = nose[1], at_nose[:, 1].max()
        k = (best[2] - best[0]) / max(1e-6, y1 - y0)

        def side(p, k=k, n=best[0], y0=y0, nose_row=best[1], nz=nose[2]):
            return n + (p[:, 1] - y0) * k, nose_row + (nz - p[:, 2]) * k
        out.append(("side", ph, side))
    return out


# --- Model landmarks ----------------------------------------------------------------------


def group_points(obj, names):
    idx = {obj.vertex_groups[n].index for n in names if n in obj.vertex_groups}
    pts = []
    for v in obj.data.vertices:
        for g in v.groups:
            if g.group in idx and g.weight > 0.5:
                pts.append(obj.matrix_world @ v.co)
                break
    return pts


def model_landmarks(body, eyes_obj):
    co = body.co
    zs = [c.z for c in co]
    floor = min(zs)
    lm = {"sole": floor}
    if eyes_obj is not None:
        bb = [eyes_obj.matrix_world @ Vector(c) for c in eyes_obj.bound_box]
        lm["eyes"] = sum(p.z for p in bb) / 8.0
    lips = group_points(body.obj, ["lips"])
    if lips:
        lm["mouth"] = sum(p.z for p in lips) / len(lips)
    head = [c for i, c in enumerate(co) if body.top_group[i] in ("head", "scalp", "ears", "lips")]
    lm["skull"] = max(c.z for c in head) if head else max(zs)
    front_head = [c for c in head if c.y < -0.03 and abs(c.x) < 0.04]
    if "mouth" in lm and front_head:
        below = [c.z for c in front_head if c.z < lm["mouth"]]
        lm["chin"] = min(below) if below else lm["mouth"] - 0.04
    ears = group_points(body.obj, ["ears"])
    if ears:
        lm["ear_x"] = (min(p.x for p in ears), max(p.x for p in ears))
    if head:
        lm["head_y"] = (min(c.y for c in head), max(c.y for c in head))
    return lm


class Mapping:
    """Model point → photo pixel, per view: heights by landmarks, sideways
    by the person's height (the head by its own width), arms moved onto
    the photo's arms."""

    def __init__(self, lm, photos, marks, height):
        self.lm = lm
        self.photos = photos
        self.height = height
        self.knots = {}
        for view, ph in photos.items():
            m = marks.get(view, {})
            mz = [lm["sole"]]
            pf = [0.0]
            for key in ("chin", "mouth", "eyes", "skull"):
                if key in lm and key in m:
                    mz.append(lm[key])
                    pf.append(ph.f_of_px(m[key]))
            self.knots[view] = (np.array(mz), np.array(pf))
        self.marks = marks

    def f(self, view, z):
        mz, pf = self.knots[view]
        # Past the last knot: on at the body's own scale.
        out = np.interp(z, mz, pf)
        top = z > mz[-1]
        out[top] = pf[-1] + (z[top] - mz[-1]) / self.height
        return out

    def head_weight(self, z):
        chin = self.lm.get("chin", self.lm["sole"] + self.height * 0.86)
        return np.clip((z - (chin - 0.03)) / 0.04, 0.0, 1.0)

    def to_px(self, view, p, arm_shift=None):
        """p: (n, 3) model points → (xs, ys) pixels in that view's photo."""
        ph = self.photos[view]
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        f = self.f(view, z)
        ys = ph.y_of(f)
        hw = self.head_weight(z)
        m = self.marks.get(view, {})
        if view in ("front", "back"):
            sign = 1.0 if view == "front" else -1.0
            body_u = x / self.height * ph.hpx
            if arm_shift is not None:
                body_u = body_u + arm_shift
            head_u = body_u
            if "ears" in m and "ear_x" in self.lm:
                ex0, ex1 = self.lm["ear_x"]
                px0, px1 = m["ears"]
                k = (px1 - px0) / max(1e-6, ex1 - ex0)
                head_u = (x - (ex0 + ex1) / 2.0) * k + ((px0 + px1) / 2.0 - ph.centre) * sign
            u = body_u * (1 - hw) + head_u * hw
            xs = ph.centre + sign * u
        else:
            body_u = y / self.height * ph.hpx + m.get("body_dx", 0.0)
            head_u = body_u
            if "nose_back" in m and "head_y" in self.lm:
                hy0, hy1 = self.lm["head_y"]
                px0, px1 = m["nose_back"]
                k = (px1 - px0) / max(1e-6, hy1 - hy0)
                head_u = (y - hy0) * k + (px0 - ph.centre)
            u = body_u * (1 - hw) + head_u * hw
            xs = ph.centre + u
        return xs, ys


# --- Posing as in the photos ------------------------------------------------------------------


def pose_arms_down(rig, out_deg=7.0):
    """Upper arms down beside the body, a little out; forearms on in line.
    Then the pose becomes the rest pose (the meshes baked into it)."""
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for side, upper, lower in ((1, "upperarm_l", "lowerarm_l"), (-1, "upperarm_r", "lowerarm_r")):
        if upper not in rig.pose.bones:
            continue
        b = rig.data.bones[upper]
        # Which side the arm is on, from where it points.
        along = (b.tail_local - b.head_local).normalized()
        s = 1.0 if along.x > 0 else -1.0
        target = Vector((s * math.sin(math.radians(out_deg)), 0.02, -math.cos(math.radians(out_deg)))).normalized()
        for name in (upper, lower):
            if name not in rig.pose.bones:
                continue
            bone = rig.data.bones[name]
            pb = rig.pose.bones[name]
            bpy.context.view_layer.update()
            cur = (pb.tail - pb.head).normalized()
            rot = cur.rotation_difference(target if name == upper else (target + Vector((0, -0.12, 0))).normalized())
            head = pb.head.copy()
            pb.matrix = Matrix.Translation(head) @ rot.to_matrix().to_4x4() @ Matrix.Translation(-head) @ pb.matrix
            bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    # Bake the pose into every mesh, then make it the rest pose.
    meshes = [o for o in bpy.data.objects if o.type == "MESH" and any(m.type == "ARMATURE" and m.object == rig for m in o.modifiers)]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        for ob in bpy.context.view_layer.objects:
            ob.select_set(ob == o)
        if o.data.shape_keys:
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
        for m in list(o.modifiers):
            if m.type in ("MASK", "SUBSURF"):
                try:
                    bpy.ops.object.modifier_apply(modifier=m.name)
                except Exception:
                    o.modifiers.remove(m)
        for m in list(o.modifiers):
            if m.type == "ARMATURE":
                bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = rig
    for ob in bpy.context.view_layer.objects:
        ob.select_set(ob == rig)
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in meshes:
        am = o.modifiers.new("rig", "ARMATURE")
        am.object = rig


# --- Clothes from the photos -----------------------------------------------------------------------


def lungi_from_photos(body, mapping, photos, spec):
    """A tube from the waist to the hem, as wide (front photo) and as deep
    (side photo) as the lungi is at each height."""
    fr, sd = photos["front"], photos["side"]
    waist_f, hem_f = spec["waist"], spec["hem"]
    rings, sides = 18, 40
    H = mapping.height
    # Model heights for photo fractions (front view's knots, inverted).
    mz, pf = mapping.knots["front"]
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    rows = []
    for r in range(rings + 1):
        f = waist_f + (hem_f - waist_f) * r / rings
        z = float(np.interp(f, pf, mz))
        a = fr.row(f)
        b = sd.row(f)
        if a is None or b is None:
            continue
        x0, x1 = a["trunk"]
        y0, y1 = b["trunk"]
        cx = (x0 + x1) / 2 * H
        hx = (x1 - x0) / 2 * H + spec.get("ease", 0.006)
        cy = (y0 + y1) / 2 * H - spec.get("body_dy", 0.0)
        hy = (y1 - y0) / 2 * H + spec.get("ease", 0.006)
        row = []
        for s in range(sides):
            ang = s * math.tau / sides
            # A rounded box (cloth over two legs is not an ellipse).
            c, si = math.cos(ang), math.sin(ang)
            ex = 2.0 / 3.0
            px = cx + hx * math.copysign(abs(c) ** ex, c)
            py = cy + hy * math.copysign(abs(si) ** ex, si)
            row.append(bm.verts.new((px, py, z)))
        rows.append(row)
    for r in range(len(rows) - 1):
        for s in range(sides):
            s2 = (s + 1) % sides
            face = bm.faces.new((rows[r][s], rows[r][s2], rows[r + 1][s2], rows[r + 1][s]))
            for loop, (uu, vv) in zip(face.loops, [(s, r), (s + 1, r), (s + 1, r + 1), (s, r + 1)]):
                loop[uv].uv = (uu / sides, vv / max(1, len(rows) - 1))
    bm.normal_update()
    mat = bpy.data.materials.new("lungi")
    obj = clothes.new_object("lungi", bm, mat)
    clothes.bind(obj, body.obj)
    return obj


def shirt_from_photos(body, mapping, spec):
    """The body's surface from the shirt's hem to the neck, the sleeves to
    where they end in the photo, loose."""
    mz, pf = mapping.knots["front"]
    bottom = float(np.interp(spec["hem"], pf, mz))
    neck = float(np.interp(spec["neck"], pf, mz))
    sleeve_z = float(np.interp(spec["sleeve"], pf, mz))
    src = body.obj
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(src.evaluated_get(deps))
    mesh.transform(src.matrix_world)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bpy.data.meshes.remove(mesh)
    bm.verts.ensure_lookup_table()
    keep = set()
    for v in bm.verts:
        c = v.co
        g = body.top_group[v.index]
        if c.z < bottom or c.z > neck:
            continue
        if any(w in g for w in ("thigh", "calf", "foot", "ball", "head", "neck")):
            continue
        if body.is_arm(v.index) and c.z < sleeve_z:
            continue
        keep.add(v.index)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
    for e in bm.edges:
        if not e.is_boundary:
            continue
        for v in e.verts:
            if v.co.z < bottom + 0.05:
                v.co.z = bottom
            elif v.co.z > neck - 0.05:
                v.co.z = min(v.co.z, neck)
    bm.normal_update()
    for v in bm.verts:
        lift = spec.get("lift", 0.016)
        if v.co.z < bottom + 0.15:
            lift += 0.02 * (1.0 - (v.co.z - bottom) / 0.15)
        v.co += v.normal * lift
    mat = bpy.data.materials.new("shirt")
    obj = clothes.new_object("shirt", bm, mat)
    clothes.bind(obj, body.obj)
    return obj


def gamchha_from_photos(body, mapping, photos, spec):
    """Two strips where the photos show the red cloth (front and back, on
    his left shoulder), joined over the shoulder, a little thick."""
    H = mapping.height
    mz, pf = mapping.knots["front"]
    top_f, bottom_front, bottom_back = spec["top"], spec["bottom_front"], spec["bottom_back"]
    x0f, x1f = spec["x_front"]
    x0b, x1b = spec["x_back"]
    rows = []
    off = spec.get("off", 0.035)

    def surface_y(x, z, front):
        pts = [body.co[i] for i in range(len(body.co)) if abs(body.co[i].x - x) < 0.03 and abs(body.co[i].z - z) < 0.03
               and not any(w in body.top_group[i] for w in ("hand", "lowerarm"))]
        if not pts:
            return None
        return (min(p.y for p in pts) - off) if front else (max(p.y for p in pts) + off)

    n = 8
    front_rows, back_rows = [], []
    for k in range(n + 1):
        f = bottom_front + (top_f - bottom_front) * k / n
        z = float(np.interp(f, pf, mz))
        row = []
        for x in (x0f * H, x1f * H):
            y = surface_y(x, z, True)
            if y is not None:
                row.append(Vector((x, y, z)))
        if len(row) == 2:
            front_rows.append(row)
    for k in range(n + 1):
        f = top_f + (bottom_back - top_f) * k / n
        z = float(np.interp(f, pf, mz))
        row = []
        # The back photo is mirrored: his left is on its left.
        for x in (-x1b * H, -x0b * H):
            y = surface_y(x, z, False)
            if y is not None:
                row.append(Vector((x, y, z)))
        if len(row) == 2:
            back_rows.append(row)
    # Over the shoulder: rows from the top front row to the top back row,
    # each lying on the top of the shoulder there (the highest body point
    # near it, not the head or the arm below), so it drapes, not a flat lid.
    torso = [i for i in range(len(body.co))
             if not any(w in body.top_group[i] for w in ("head", "ears", "scalp", "lips", "neck", "hand", "lowerarm"))]

    def top_z(x, y, floor_z):
        zs = [body.co[i].z for i in torso if abs(body.co[i].x - x) < 0.02 and abs(body.co[i].y - y) < 0.02]
        return max([floor_z] + zs)

    if front_rows and back_rows:
        a, b = front_rows[-1], back_rows[0]
        mids = []
        m = 6
        for k in range(1, m):
            t = k / m
            row = []
            for i in range(2):
                p = a[i].lerp(b[i], t)
                # A rounded arch: never below the line, lifted by the cloth.
                arch = math.sin(t * math.pi) * 0.012
                # Never above the higher end row by more than the arch: the
                # neck beside it must not lift the cloth.
                z = min(top_z(p.x, p.y, p.z - 0.2) + off * 0.8, max(a[i].z, b[i].z) + 0.03) + arch
                row.append(Vector((p.x, p.y, z)))
            mids.append(row)
        rows = front_rows + mids + back_rows
    else:
        rows = front_rows + back_rows
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    vrows = [[bm.verts.new(p) for p in row] for row in rows]
    for k in range(len(vrows) - 1):
        face = bm.faces.new((vrows[k][0], vrows[k][1], vrows[k + 1][1], vrows[k + 1][0]))
        for loop, (uu, vv) in zip(face.loops, [(0, k), (1, k), (1, k + 1), (0, k + 1)]):
            loop[uv].uv = (uu, vv / max(1, len(vrows) - 1))
    bm.normal_update()
    mat = bpy.data.materials.new("gamchha")
    mat.use_backface_culling = False
    obj = clothes.new_object("gamchha", bm, mat)
    sol = obj.modifiers.new("thick", "SOLIDIFY")
    sol.thickness = spec.get("thick", 0.02)
    bpy.context.view_layer.objects.active = obj
    for ob in bpy.context.view_layer.objects:
        ob.select_set(ob == obj)
    bpy.ops.object.modifier_apply(modifier=sol.name)
    clothes.bind(obj, body.obj)
    return obj


def trim_by_colour(obj, mapping, photos, keep, region=None, side_mirror_above=None):
    """Takes away the faces of obj that the photos show as something else
    (keep(colours) is False), inside region(centres, normals) if given: the
    hair cap where there is skin, the shirt's open collar. A face goes only
    if most faces around it go too, so the edge is clean. Returns how many
    went."""
    mw = obj.matrix_world
    nm = mw.to_3x3()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    if not bm.faces:
        bm.free()
        return 0
    cs = np.array([tuple(mw @ f.calc_center_median()) for f in bm.faces])
    ns = np.array([tuple((nm @ f.normal).normalized()) for f in bm.faces])
    col, w = colour_at(cs, ns, mapping, photos, None, side_mirror_above)
    go = (keep(col) < 0.5) & (w > 1e-3)
    if region is not None:
        go &= region(cs, ns)
    # One pass of the majority of each face's neighbours (by edge).
    index = {f: i for i, f in enumerate(bm.faces)}
    smooth = go.copy()
    for f in bm.faces:
        near = {index[g] for e in f.edges for g in e.link_faces if g is not f}
        if near:
            votes = sum(1 for j in near if go[j])
            smooth[index[f]] = (votes + (1 if go[index[f]] else 0)) * 2 > len(near) + 1
    gone = [f for f in bm.faces if smooth[index[f]]]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    return len(gone)


def hair_like(col):
    """Hair: dark, or grey (little colour); skin is brown and stronger."""
    mx = col.max(1)
    ch = mx - col.min(1)
    sat = ch / np.maximum(mx, 1e-6)
    return ((mx < 0.42) | (sat < 0.22)).astype(np.float32)


def hide_under(body_obj, shirt_hem_z, lungi_hem_z):
    """Takes away the skin under the shirt and the lungi (it would poke
    through and is never seen)."""
    names = {g.index: g.name.lower() for g in body_obj.vertex_groups}
    bm = bmesh.new()
    bm.from_mesh(body_obj.data)
    deform = bm.verts.layers.deform.active
    gone = []
    for v in bm.verts:
        best, w = "", 0.0
        for gi, gw in v[deform].items():
            n = names.get(gi, "")
            if gw > w and n in ("pelvis", "spine_01", "spine_02", "spine_03", "thigh_l", "thigh_r"):
                best, w = n, gw
        z = (body_obj.matrix_world @ v.co).z
        if best and w > 0.6 and lungi_hem_z + 0.06 < z < shirt_hem_z + 0.25:
            gone.append(v)
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(body_obj.data)
    bm.free()


# --- Painting from the photos -----------------------------------------------------------------------


# --- A shape made by an image-to-3D model (ai3d.py) -------------------------------------------------


def ai_body(path, body, spec):
    """The AI's shape of him (a .glb of one bare mesh) in place of the
    MakeHuman body: fewer faces for a phone, his height and standing where
    the body stands (feet on its floor, the middle of his hips on x = 0 and
    y = 0, as the photos are measured), smooth."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    if not meshes:
        raise RuntimeError("no mesh in " + path)
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in meshes:
        o.select_set(True)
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
    obj.name = "ai_body"
    me = obj.data
    me.materials.clear()
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(me)
    bm.free()
    # His height, feet on the body's floor, the middle of his hips at x = 0
    # and y = 0 (on the full shape, so a copy of it lines up for baking).
    co = np.empty(len(me.vertices) * 3, dtype=np.float64)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    z0, z1 = co[:, 2].min(), co[:, 2].max()
    co = (co - np.array([0.0, 0.0, z0])) * (body.height / (z1 - z0))
    band = np.abs(co[:, 2] - body.height * 0.5) < body.height * 0.012
    cx = (co[band, 0].min() + co[band, 0].max()) / 2.0
    cy = (co[band, 1].min() + co[band, 1].max()) / 2.0
    co[:, 0] -= cx
    co[:, 1] -= cy
    co[:, 2] += body.floor
    me.vertices.foreach_set("co", co.ravel())
    me.update()
    # The full shape kept aside: its fine folds are baked into a normal map.
    if spec.get("bake_normals", True):
        high = obj.copy()
        high.data = me.copy()
        high.name = "ai_high"
        bpy.context.collection.objects.link(high)
        for p in high.data.polygons:
            p.use_smooth = True
        obj["ai_high"] = high.name
    faces = len(me.polygons)
    target = spec.get("faces", 24000)
    if faces > target:
        for o in bpy.context.view_layer.objects:
            o.select_set(o == obj)
        bpy.context.view_layer.objects.active = obj
        dec = obj.modifiers.new("fewer", "DECIMATE")
        dec.ratio = target / faces
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
    for p in me.polygons:
        p.use_smooth = True
    me.update()
    return obj


def ai_head(path, ai, alm, cut_z, spec):
    """A head made by the image-to-3D model from the close-ups of his face
    (a bust: head, neck, collar), in place of the body shape's coarse head:
    its largest piece only, scaled so its width at the tip of the nose (ear
    to ear) is the body's there, moved so the noses meet, cut below the
    neck a little under cut_z (the body is cut at cut_z), the cut edge
    drawn onto the body's neck. Keeps a full copy for baking its folds.
    Returns the head object."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new if o.type == "MESH"]
    for o in bpy.context.view_layer.objects:
        o.select_set(o in meshes)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    head = meshes[0]
    mw = head.matrix_world.copy()
    head.parent = None
    head.matrix_world = mw
    for o in bpy.context.view_layer.objects:
        o.select_set(o == head)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in new:
        if o != head and o.name in bpy.data.objects:
            bpy.data.objects.remove(o, do_unlink=True)
    head.data.materials.clear()
    # Only the largest piece (stray slivers go).
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=1e-5)
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    pieces = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    head = max(pieces, key=lambda o: len(o.data.vertices))
    for o in pieces:
        if o != head:
            bpy.data.objects.remove(o, do_unlink=True)
    head.name = "ai_head"

    def cloud(obj):
        c = np.empty(len(obj.data.vertices) * 3)
        obj.data.vertices.foreach_get("co", c)
        return c.reshape(-1, 3)

    hc = cloud(head)
    bc = cloud(ai)
    # The bust's nose: the most forward point in its upper half, near the middle.
    zmid = (hc[:, 2].min() + hc[:, 2].max()) / 2.0
    xmid = (hc[:, 0].min() + hc[:, 0].max()) / 2.0
    wid = hc[:, 0].max() - hc[:, 0].min()
    up = hc[(hc[:, 2] > zmid) & (np.abs(hc[:, 0] - xmid) < wid * 0.06)]
    hn = up[np.argmin(up[:, 1])]
    band = hc[np.abs(hc[:, 2] - hn[2]) < (hc[:, 2].max() - hc[:, 2].min()) * 0.006]
    bust_w = band[:, 0].max() - band[:, 0].min()
    bn = np.array(alm["nose"])
    bb = bc[(np.abs(bc[:, 2] - bn[2]) < 0.008) & (np.abs(bc[:, 0]) < 0.14)]
    body_w = bb[:, 0].max() - bb[:, 0].min()
    k = body_w / bust_w * spec.get("scale", 1.0)
    hc = (hc - hn) * k + bn
    head.data.vertices.foreach_set("co", hc.ravel())
    head.data.update()
    overlap = spec.get("overlap", 0.015)
    # The full shape, for baking.
    high = head.copy()
    high.data = head.data.copy()
    high.name = "ai_head_high"
    bpy.context.collection.objects.link(high)
    # Below the chin only the neck stays (inside a round of `neck_r` about
    # the neck's middle): the collar, shoulders and gamchha are the body's.
    neck = neck_axis(alm)
    r = spec.get("neck_r", 0.085)
    chin = alm["chin"]

    def drop(c):
        if c.z < cut_z - overlap:
            return True
        return c.z < chin and math.hypot(c.x - neck[0], c.y - neck[1]) > r

    for o in (head, high):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        gone = [f for f in bm.faces if drop(f.calc_center_median())]
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        for p in o.data.polygons:
            p.use_smooth = True
        o.data.update()
    head["ai_high"] = high.name
    faces = len(head.data.polygons)
    target = spec.get("faces", 14000)
    if faces > target:
        for o in bpy.context.view_layer.objects:
            o.select_set(o == head)
        bpy.context.view_layer.objects.active = head
        dec = head.modifiers.new("fewer", "DECIMATE")
        dec.ratio = target / faces
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
    # The cut edge drawn onto the body's neck, fading out over a few cm.
    seam = head.vertex_groups.new(name="seam")
    reach = spec.get("seam", 0.025)
    for v in head.data.vertices:
        w = 1.0 - (v.co.z - (cut_z - overlap)) / (overlap + reach)
        if w > 0:
            seam.add([v.index], min(1.0, w), "REPLACE")
    sw = head.modifiers.new("onto_neck", "SHRINKWRAP")
    sw.target = ai
    sw.wrap_method = "NEAREST_SURFACEPOINT"
    sw.vertex_group = "seam"
    sw.offset = 0.001
    for o in bpy.context.view_layer.objects:
        o.select_set(o == head)
    bpy.context.view_layer.objects.active = head
    bpy.ops.object.modifier_apply(modifier=sw.name)
    g = head.vertex_groups.get("seam")
    if g is not None:
        head.vertex_groups.remove(g)
    return head


def neck_axis(alm):
    """Where the middle of his neck is, across: under the nose, about half
    way from its tip to the back of the head."""
    nose = alm["nose"]
    y0, y1 = alm.get("head_y", (nose[1], nose[1] + 0.21))
    return (nose[0], y0 + (y1 - y0) * 0.55)


def cut_for_head(obj, alm, z, r=0.085):
    """Takes away the body's head (above the chin) and its neck above
    height z (inside a round of r about the neck's middle): the collar,
    shoulders and gamchha round it stay."""
    neck = neck_axis(alm)
    chin = alm["chin"]
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    mw = obj.matrix_world

    def drop(c):
        return c.z > chin or (c.z > z and math.hypot(c.x - neck[0], c.y - neck[1]) < r)
    gone = [f for f in bm.faces if drop(mw @ f.calc_center_median())]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()


def split_head(obj, below_chin_z):
    """The head (faces above a little under the chin) as an object of its
    own, so it gets a whole texture to itself. Returns it."""
    head = obj.copy()
    head.data = obj.data.copy()
    head.name = "ai_head"
    bpy.context.collection.objects.link(head)
    mw = obj.matrix_world
    for o, keep_head in ((head, True), (obj, False)):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        gone = [f for f in bm.faces if ((mw @ f.calc_center_median()).z > below_chin_z) != keep_head]
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        loose = [v for v in bm.verts if not v.link_faces]
        bmesh.ops.delete(bm, geom=loose, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
    return head


def bake_normals(low, size):
    """The full AI shape's fine folds (cloth creases, the face, the hair)
    baked from the kept copy onto the lighter one as a tangent-space normal
    map, wired into its painted material. The copy then goes. Returns the
    map's size, or 0 when there was nothing to bake."""
    name = low.get("ai_high")
    high = bpy.data.objects.get(name) if name else None
    if high is None or not low.data.materials:
        return 0
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 1
    img = bpy.data.images.new(low.name + "_normal", size, size, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    mat = low.data.materials[0]
    nt = mat.node_tree
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = img
    tex.interpolation = "Linear"
    for n in nt.nodes:
        n.select = False
    tex.select = True
    nt.nodes.active = tex
    for o in bpy.context.view_layer.objects:
        o.select_set(o in (low, high))
    bpy.context.view_layer.objects.active = low
    bpy.ops.object.bake(type="NORMAL", use_selected_to_active=True, cage_extrusion=0.012,
                        max_ray_distance=0.03, normal_space="TANGENT", margin=8)
    img.pack()
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nm.inputs["Strength"].default_value = 1.0
    nt.links.new(tex.outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    del low["ai_high"]
    return size


def ai_landmarks(obj, body, photos, marks):
    """Where the AI's shape has the head's marks, so its face meets the
    photo's: the tip of the nose (the most forward point between mouth and
    eyes) sets the eyes, mouth, chin and skull at the photo's spacing; the
    head's width at the eyes (temple to temple) and its depth at the nose
    (tip to the back of the head) scale the face across."""
    me = obj.data
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    H, floor = body.height, body.floor
    ph = photos["front"]
    m = marks.get("front", {})
    f = {k: ph.f_of_px(m[k]) for k in ("chin", "mouth", "eyes", "skull") if k in m}
    lm = {"sole": floor}
    if not {"mouth", "eyes"} <= set(f):
        return lm
    f_nose = f["mouth"] + (f["eyes"] - f["mouth"]) * 0.45
    lo, hi = floor + (f["mouth"] - 0.01) * H, floor + (f["eyes"] + 0.01) * H
    face = co[(co[:, 2] > lo) & (co[:, 2] < hi) & (np.abs(co[:, 0]) < 0.03)]
    if len(face) == 0:
        return lm
    nose = face[np.argmin(face[:, 1])]
    shift = nose[2] - (floor + f_nose * H)
    for k, v in f.items():
        lm[k] = floor + v * H + shift
    at_eyes = co[(np.abs(co[:, 2] - lm["eyes"]) < 0.012) & (np.abs(co[:, 0]) < 0.14)]
    if len(at_eyes):
        lm["ear_x"] = (float(at_eyes[:, 0].min()), float(at_eyes[:, 0].max()))
    at_nose = co[(np.abs(co[:, 2] - nose[2]) < 0.012) & (np.abs(co[:, 0]) < 0.1)]
    if len(at_nose):
        lm["head_y"] = (float(at_nose[:, 1].min()), float(at_nose[:, 1].max()))
    lm["nose"] = [round(float(x), 4) for x in nose]
    lm["shift"] = round(float(shift), 4)
    return lm


ARM_PARTS = ("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky")


def split_arms(obj, photos, body, margin=0.012, margin_in=0.03):
    """The AI's shape is one skin: weights carried from the nearest body
    point let the shirt's side, the lungi by the hands and the gamchha on
    the chest follow an arm (a web of cloth when he waves or holds the
    handlebar). At each height where the front photo shows the arms apart
    from the body, a point inside the body's span loses its arm weights and
    a point outside it keeps only them. Returns how many points changed."""
    ph = photos["front"]
    names = {g.index: g.name.lower() for g in obj.vertex_groups}
    arm = {i for i, n in names.items() if any(w in n for w in ARM_PARTS)}
    mw = obj.matrix_world
    changed = 0
    for v in obj.data.vertices:
        p = mw @ v.co
        f = (p.z - body.floor) / body.height
        r = ph.row(f)
        if not r or len(r.get("spans", [])) < 3:
            continue
        spans = r["spans"]
        trunk = min(spans, key=lambda s: abs((s[0] + s[1]) / 2.0))
        # Facing the camera, his left (+x) is on the photo's right, so the
        # spans (from the photo's middle) are in the model's x.
        x0, x1 = trunk[0] * body.height, trunk[1] * body.height
        # Well inside only: an arm's own side, a little off where the photo
        # puts it, must not lose its arm.
        inside = x0 + margin_in < p.x < x1 - margin_in
        outside = p.x < x0 - margin or p.x > x1 + margin
        if not (inside or outside):
            continue
        ws = {g.group: g.weight for g in v.groups if g.weight > 0}
        keep = {k: w for k, w in ws.items() if (k in arm) == outside}
        if not keep or len(keep) == len(ws):
            continue
        total = sum(keep.values())
        for k in ws:
            if k in keep:
                obj.vertex_groups[k].add([v.index], keep[k] / total, "REPLACE")
            else:
                obj.vertex_groups[k].remove([v.index])
        changed += 1
    return changed


def arm_tubes(obj, human, rig, radius=0.072):
    """Above the elbows, where the arms touch the body in the photos, only
    what lies around an upper arm's bone moves with that arm (a tube of
    `radius` metres, roomy for a loose sleeve). Anything else up there that
    took arm weights (the gamchha hanging on the chest, the shirt's front
    beside the arm) takes instead the weights of the nearest point of the
    body that is not an arm. Below the elbows split_arms does it by the
    photo, where the arms hang apart. Returns how many points changed."""
    from mathutils.kdtree import KDTree
    mw_rig = rig.matrix_world
    chains = {}
    elbow_z = 1e9
    for side in ("l", "r"):
        b = rig.data.bones.get("upperarm_" + side)
        if b is None:
            continue
        head = mw_rig @ b.head_local
        tail = mw_rig @ b.tail_local
        elbow_z = min(elbow_z, tail.z)
        chains[side] = [(head, tail, radius)]

    def near_arm(p, side):
        for a, b, r in chains.get(side, []):
            ab = b - a
            t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
            if (a + ab * t - p).length < r:
                return True
        return False

    hnames = {g.index: g.name for g in human.vertex_groups}
    arm_h = {i for i, n in hnames.items() if any(w in n.lower() for w in ARM_PARTS)}
    body_pts = []
    for v in human.data.vertices:
        gs = [(g.group, g.weight) for g in v.groups if g.weight > 0.01]
        if gs and not any(g in arm_h for g, _ in gs):
            body_pts.append((human.matrix_world @ v.co, gs))
    tree = KDTree(len(body_pts))
    for i, (p, _) in enumerate(body_pts):
        tree.insert(p, i)
    tree.balance()
    names = {g.index: g.name for g in obj.vertex_groups}
    arm = {i for i, n in names.items() if any(w in n.lower() for w in ARM_PARTS)}
    by_name = {g.name: g for g in obj.vertex_groups}
    mw = obj.matrix_world
    changed = 0
    for v in obj.data.vertices:
        ws = {g.group: g.weight for g in v.groups if g.weight > 0}
        if not any(k in arm for k in ws):
            continue
        p = mw @ v.co
        if p.z < elbow_z or near_arm(p, "l") or near_arm(p, "r"):
            continue
        _, i, _ = tree.find(p)
        for k in ws:
            obj.vertex_groups[k].remove([v.index])
        total = sum(w for _, w in body_pts[i][1])
        for g, w in body_pts[i][1]:
            name = hnames[g]
            if name not in by_name:
                by_name[name] = obj.vertex_groups.new(name=name)
            by_name[name].add([v.index], w / total, "REPLACE")
        changed += 1
    return changed


def cut_webs(obj, rig):
    """Below the elbows the AI's shape often joins a hand or a forearm to
    the lungi or the shirt's side with a thin skin of faces: when the arm
    moves it stretches into a sheet. Faces there with one corner moving
    plainly with an arm and another plainly with the body go (blended
    corners stay, so the arm itself keeps its skin). Returns how many."""
    mw_rig = rig.matrix_world
    tails = [mw_rig @ rig.data.bones[b].tail_local for b in ("upperarm_l", "upperarm_r") if b in rig.data.bones]
    if not tails:
        return 0
    elbow_z = min(t.z for t in tails)
    names = {g.index: g.name.lower() for g in obj.vertex_groups}
    arm = {i for i, n in names.items() if any(w in n for w in ARM_PARTS)}
    share = []
    for v in obj.data.vertices:
        total = sum(g.weight for g in v.groups)
        on_arm = sum(g.weight for g in v.groups if g.group in arm)
        share.append(on_arm / total if total > 0 else 0.0)
    mw = obj.matrix_world
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.verts.ensure_lookup_table()
    gone = []
    for f in bm.faces:
        if (mw @ f.calc_center_median()).z > elbow_z:
            continue
        s = [share[v.index] for v in f.verts]
        if max(s) > 0.8 and min(s) < 0.2:
            gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context="FACES_ONLY")
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    return len(gone)


def vertex_visibility(obj, whole=None):
    """For each vertex, whether each photo's camera sees it (1) or another
    part of him is in the way (0): front from -Y, back from +Y, the side
    from its own side (+X, or -X for his right, mirrored). `whole`: the
    whole of him to test against, when obj is only a part."""
    from mathutils.bvhtree import BVHTree
    deps = bpy.context.evaluated_depsgraph_get()
    tree = BVHTree.FromObject(whole or obj, deps)
    mw = obj.matrix_world
    nm = mw.to_3x3()
    n = len(obj.data.vertices)
    vis = {"front": np.ones(n), "back": np.ones(n), "side": np.ones(n)}
    for v in obj.data.vertices:
        p = mw @ v.co
        nrm = (nm @ v.normal).normalized()
        for view, d in (("front", Vector((0, -1, 0))), ("back", Vector((0, 1, 0))),
                        ("side", Vector((1, 0, 0)) if nrm.x >= 0 else Vector((-1, 0, 0)))):
            hit = tree.ray_cast(p + nrm * 0.003 + d * 0.003, d)
            if hit[0] is not None:
                vis[view][v.index] = 0.0
    return vis


def ensure_uv(obj, angle=72, margin=0.004):
    if obj.data.uv_layers:
        return
    bpy.context.view_layer.objects.active = obj
    for ob in bpy.context.view_layer.objects:
        ob.select_set(ob == obj)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin)
    bpy.ops.object.mode_set(mode="OBJECT")


def cylinder_uv(obj):
    """A head unwrapped like a label round a jar: u the angle round the
    vertical through its middle (the seam at the back of the head), v the
    height. One piece, so the face gets the texture's full width and no
    seams cross it. Faces across the seam reach past u = 1 (the texture
    repeats)."""
    me = obj.data
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    cx = (co[:, 0].min() + co[:, 0].max()) / 2.0
    cy = (co[:, 1].min() + co[:, 1].max()) / 2.0
    z0, z1 = co[:, 2].min(), co[:, 2].max()
    # 0.5 at the face (-y), 0 and 1 at the back.
    u = np.arctan2(co[:, 0] - cx, -(co[:, 1] - cy)) / (2 * math.pi) + 0.5
    v = (co[:, 2] - z0) / max(1e-6, z1 - z0)
    bm = bmesh.new()
    bm.from_mesh(me)
    uvl = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        us = [u[l.vert.index] for l in f.loops]
        wrap = max(us) - min(us) > 0.5
        for l in f.loops:
            uu = u[l.vert.index]
            if wrap and uu < 0.5:
                uu += 1.0
            l[uvl].uv = (uu, v[l.vert.index])
    bm.to_mesh(me)
    bm.free()
    me.update()


def paint(obj, mapping, photos, size, arm_fix, roughness=0.8, base=None, side_mirror_above=None, skin_below=None,
          visibility=None):
    """Paints obj's texture from the photos (see the module's notes). On the
    arms and legs below skin_below (a height), only skin-coloured pixels are
    taken: where a view
    sees the shirt, the lungi or the gamchha in front of an arm or a leg (the
    inside of the arm, the palm against the lungi, a calf behind the hem),
    that view is left out, and the texel is filled from its neighbours."""
    ensure_uv(obj)
    mesh = obj.data
    mesh.calc_loop_triangles()
    uvl = mesh.uv_layers.active.data
    mw = obj.matrix_world
    nm = mw.to_3x3()
    co = np.array([tuple(mw @ v.co) for v in mesh.vertices])
    nr = np.array([tuple((nm @ v.normal).normalized()) for v in mesh.vertices])
    limb = None
    if skin_below is not None:
        # Arms and legs, by the bone that moves each vertex most.
        names = {g.index: g.name.lower() for g in obj.vertex_groups}
        limb = np.zeros(len(mesh.vertices), dtype=np.float32)
        for v in mesh.vertices:
            best, w = "", 0.0
            for g in v.groups:
                if g.weight > w:
                    best, w = names.get(g.group, ""), g.weight
            if any(k in best for k in clothes.ARM_WORDS + clothes.LEG_WORDS):
                limb[v.index] = 1.0
    img = np.zeros((size, size, 3), dtype=np.float32)
    have = np.zeros((size, size), dtype=bool)
    # Limb texels no photo shows as skin (a palm against the lungi, a knee
    # under it), and limb texels that took a photo's skin.
    limb_empty = np.zeros((size, size), dtype=bool)
    limb_done = np.zeros((size, size), dtype=bool)
    if base is not None:
        img[:] = base
    # A triangle past u = 1 (across a wrapped seam) is painted where the
    # repeating texture shows it too: once more, a texture's width back.
    # Texels no view sees (the crown of the head seen from above, the
    # inside of a boat), with where they are on the model: filled after
    # from the nearest point of the model a view does see.
    seen_pos, seen_col, seen_nrm, hidden = [], [], [], []
    jobs = []
    for tri in mesh.loop_triangles:
        uv = np.array([tuple(uvl[l].uv) for l in tri.loops]) * size
        jobs.append((tri, uv))
        if uv[:, 0].max() > size:
            jobs.append((tri, uv - np.array([size, 0.0])))
    for tri, uv in jobs:
        vi = list(tri.vertices)
        x0, y0 = np.floor(uv.min(0)).astype(int)
        x1, y1 = np.ceil(uv.max(0)).astype(int)
        x0, y0 = max(x0, 0), max(y0, 0)
        x1, y1 = min(x1, size - 1), min(y1, size - 1)
        if x1 < x0 or y1 < y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
        p = np.stack([gx.ravel(), gy.ravel()], -1)
        a, b, c = uv
        v0, v1 = b - a, c - a
        d = v0[0] * v1[1] - v1[0] * v0[1]
        if abs(d) < 1e-12:
            continue
        w1 = ((p[:, 0] - a[0]) * v1[1] - v1[0] * (p[:, 1] - a[1])) / d
        w2 = (v0[0] * (p[:, 1] - a[1]) - (p[:, 0] - a[0]) * v0[1]) / d
        w0 = 1 - w1 - w2
        inside = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not inside.any():
            continue
        w = np.stack([w0, w1, w2], -1)[inside]
        pos = w @ co[vi]
        nrm = w @ nr[vi]
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-9
        tx = p[inside, 0].astype(int)
        ty = p[inside, 1].astype(int)
        only_skin = None
        if limb is not None:
            # Below the chin the body shows only skin (the clothes cover the
            # rest): no cloth colour in its texture, so none bleeds into a
            # hand or a foot when the texture is seen small.
            only_skin = pos[:, 2] < skin_below
        vis = None
        if visibility is not None:
            vis = {view: w @ v[vi] for view, v in visibility.items()}
        col, wsum = colour_at(pos, nrm, mapping, photos, arm_fix, side_mirror_above, only_skin, vis)
        ok = wsum > 1e-3
        img[ty[ok], tx[ok]] = col[ok]
        have[ty[ok], tx[ok]] = True
        if visibility is not None:
            seen_pos.append(pos[ok])
            seen_col.append(col[ok])
            seen_nrm.append(nrm[ok])
            if (~ok).any():
                hidden.append((tx[~ok], ty[~ok], pos[~ok], nrm[~ok]))
        if only_skin is not None:
            limb_empty[ty[only_skin & ~ok], tx[only_skin & ~ok]] = True
            limb_done[ty[only_skin & ok], tx[only_skin & ok]] = True
    limb_empty &= ~have
    if base is not None and limb_empty.any() and limb_done.any():
        # The model's own skin there, in the photos' skin colour: never the
        # neighbours' colours, which may be the lungi's under the cloth.
        gain = img[limb_done].mean(0) / np.maximum(base[limb_done].mean(0), 1e-3)
        img[limb_empty] = np.clip(base[limb_empty] * gain, 0, 1)
        have |= limb_empty
    if hidden and seen_pos:
        filled = fill_from_nearest(seen_pos, seen_col, seen_nrm, hidden, have, img)
        print("paint: %d hidden texels from the nearest seen point" % filled)
    # Fill the seams (texels between the pieces) from their neighbours.
    for _ in range(24 if visibility is not None else 8):
        grow = ~have & (np.roll(have, 1, 0) | np.roll(have, -1, 0) | np.roll(have, 1, 1) | np.roll(have, -1, 1))
        if not grow.any():
            break
        acc = np.zeros_like(img)
        cnt = np.zeros(have.shape, dtype=np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            hv = np.roll(np.roll(have, dy, 0), dx, 1)
            acc += np.roll(np.roll(img, dy, 0), dx, 1) * hv[..., None]
            cnt += hv
        img[grow] = acc[grow] / np.maximum(cnt[grow], 1)[:, None]
        have |= grow
    if base is None and have.any() and not have.all():
        img[~have] = img[have].mean(0)
    out = bpy.data.images.new(obj.name + "_photo", size, size)
    rgba = np.concatenate([img, np.ones((size, size, 1), dtype=np.float32)], -1)
    out.pixels[:] = rgba.ravel()
    out.pack()
    mat = bpy.data.materials.new(obj.name + "_photo")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = out
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = roughness
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25
    mesh.materials.clear()
    mesh.materials.append(mat)
    return int(have.sum())


## How sharply each view gives way to the next as the surface turns: 2
## blends them widely (photos of a real man, a little different each);
## higher, each part takes the view that faces it (cartoon views, where a
## blend shows as doubled lines). And how much more the front view counts
## on the face when there are no close-ups. Set from the spec.
VIEW_POWER = 2.0
FRONT_FACE = 1.0


def fill_from_nearest(seen_pos, seen_col, seen_nrm, hidden, have, img, most=400000, k=16):
    """Each hidden texel takes the colour of the nearest point of the model
    (in space, not on the texture sheet, where a neighbour may be another
    part of him) that a view sees, and that faces much the same way: the
    inside of an arm hanging by the shirt takes the arm's own skin, not the
    shirt a finger's width off. Returns how many."""
    from mathutils.kdtree import KDTree
    pts = np.concatenate(seen_pos)
    cols = np.concatenate(seen_col)
    nrms = np.concatenate(seen_nrm)
    if len(pts) == 0:
        return 0
    step = max(1, len(pts) // most)
    pts, cols, nrms = pts[::step], cols[::step], nrms[::step]
    tree = KDTree(len(pts))
    for i, p in enumerate(pts):
        tree.insert(p, i)
    tree.balance()
    n = 0
    for tx, ty, pos, nrm in hidden:
        for x, y, p, q in zip(tx, ty, pos, nrm):
            if have[y, x]:
                continue
            best, best_score = -1, -1e9
            for _, i, d in tree.find_n(p, k):
                # Facing the same way counts for more than a little nearer.
                score = float(np.dot(nrms[i], q)) - d * 20.0
                if score > best_score:
                    best, best_score = i, score
            if best < 0:
                continue
            img[y, x] = cols[best]
            have[y, x] = True
            n += 1
    return n


def colour_at(pos, nrm, mapping, photos, arm_fix, side_mirror_above, only_skin=None, vis=None):
    """The colour at model points (n, 3) with normals, from the photos."""
    n = pos.shape[0]
    acc = np.zeros((n, 3), dtype=np.float32)
    wsum = np.zeros(n, dtype=np.float32)
    k = VIEW_POWER
    views = {"front": np.clip(-nrm[:, 1], 0, 1) ** k, "back": np.clip(nrm[:, 1], 0, 1) ** k}
    # The side photo shows his left (+X); his right side only from it above
    # the chin (the head is near enough the same both sides).
    side_w = np.clip(nrm[:, 0], 0, 1) ** k
    if side_mirror_above is not None:
        right = np.clip(-nrm[:, 0], 0, 1) ** k * (pos[:, 2] > side_mirror_above)
        side_w = side_w + right
    views["side"] = side_w
    if FRONT_FACE > 1.0 and not getattr(mapping, "faces", None) and "chin" in getattr(mapping, "lm", {}):
        # No close-ups: the front view is the sharpest of the face; where
        # it and the side both see a cheek, the front wins (one pair of
        # eyes, not the side view's laid over them a little off).
        on_head = np.clip((pos[:, 2] - (mapping.lm["chin"] - 0.02)) / 0.03, 0.0, 1.0)
        views["front"] = views["front"] * (1.0 + (FRONT_FACE - 1.0) * on_head)
    # Close-ups of the face, far sharper there than the whole-body photos.
    faces = getattr(mapping, "faces", None)
    if faces:
        chin = mapping.lm.get("chin", mapping.lm["sole"] + mapping.height * 0.86)
        on_head = np.clip((pos[:, 2] - (chin - 0.045)) / 0.03, 0.0, 1.0)
        head = on_head * mapping.face_weight
        # The whole-body photos' front and side are far blurrier there: off.
        views["front"] = views["front"] * (1.0 - on_head)
        views["side"] = views["side"] * (1.0 - on_head)
        for kind, ph, to_px in faces:
            # Sharper falloff than the body's: where the two close-ups meet
            # on the cheek, one of them clearly wins (no doubled eyes).
            if kind == "front":
                wv = np.clip(-nrm[:, 1], 0, 1) ** 6 * head
            else:
                wv = np.abs(nrm[:, 0]) ** 6 * head
            if vis is not None and kind in vis:
                wv = wv * vis[kind]
            if not wv.any():
                continue
            xs, ys = to_px(pos)
            col, ok = ph.sample(xs, ys)
            wv = wv * ok
            acc += col * wv[:, None]
            wsum += wv
    for view, wv in views.items():
        if view not in photos or not wv.any():
            continue
        shift = arm_fix(view, pos) if arm_fix else None
        xs, ys = mapping.to_px(view, pos, shift)
        col, ok = photos[view].sample(xs, ys)
        wv = wv * ok
        if only_skin is not None:
            wv = wv * np.where(only_skin, skin_like(col), 1.0)
        if vis is not None and view in vis:
            # Hidden from that camera behind another part (an arm before the
            # body, the gamchha before the shirt): not that photo's colour.
            wv = wv * vis[view]
        acc += col * wv[:, None]
        wsum += wv
    col = acc / np.maximum(wsum, 1e-6)[:, None]
    return col, wsum


def skin_like(col):
    """Skin (brown, not as bright and strong as the orange shirt) or deep
    shadow, by colour: measured on Rahim's photos, 99% of the forearms pass
    and 13% of the shirt."""
    mx = col.max(1)
    ch = mx - col.min(1)
    r, g, b = col[:, 0], col[:, 1], col[:, 2]
    h = np.where(mx == r, ((g - b) / (ch + 1e-6)) % 6, np.where(mx == g, (b - r) / (ch + 1e-6) + 2, (r - g) / (ch + 1e-6) + 4)) * 60.0
    skin = (h >= 14) & (h <= 34) & (ch < 0.48) & (mx < 0.92)
    # Deep shadow on skin is still warm: a dark blue or green is the lungi.
    shadow = (mx < 0.25) & (r >= b) & (r >= g * 0.95)
    return (skin | shadow).astype(np.float32)


def arm_fixer(body, mapping, photos, leg_top=None):
    """Moves the model's arms and legs onto the photo's sideways: at each
    height, a limb's middle in the model against the middle of the same
    limb's span in the photo (arms: the outer spans where the row has three
    or more; legs: the two spans below the lungi). In arrays: it runs for
    every texel."""
    H = mapping.height
    step = 0.02
    zs = np.array([c.z for c in body.co])
    kmax = int(np.ceil(zs.max() / step)) + 2

    def mids_of(pick):
        out = {}
        for s in (1, -1):
            acc = np.zeros(kmax)
            cnt = np.zeros(kmax)
            for i, c in enumerate(body.co):
                if pick(i, c) and (c.x > 0) == (s > 0):
                    k = int(round(c.z / step))
                    if 0 <= k < kmax:
                        acc[k] += c.x
                        cnt[k] += 1
            m = np.full(kmax, np.nan)
            m[cnt > 0] = acc[cnt > 0] / cnt[cnt > 0]
            out[s] = m
        return out

    arm_mids = mids_of(lambda i, c: body.is_arm(i) and "clavicle" not in body.top_group[i])
    top = leg_top if leg_top is not None else body.floor + body.height * 0.2
    leg_mids = mids_of(lambda i, c: body.is_leg(i) and c.z < top)
    spans = {}
    for view in ("front", "back"):
        ph = photos.get(view)
        if ph is None:
            continue
        n = len(ph.rows)
        al, ar, ll, lr = (np.full(n, np.nan) for _ in range(4))
        for i, r in enumerate(ph.rows):
            if not r:
                continue
            sp = r["spans"]
            if len(sp) >= 3:
                al[i] = (sp[0][0] + sp[0][1]) / 2.0 * ph.hpx
                ar[i] = (sp[-1][0] + sp[-1][1]) / 2.0 * ph.hpx
            if len(sp) == 2:
                ll[i] = (sp[0][0] + sp[0][1]) / 2.0 * ph.hpx
                lr[i] = (sp[-1][0] + sp[-1][1]) / 2.0 * ph.hpx
        spans[view] = (al, ar, ll, lr)

    def fix(view, pos):
        if view not in spans:
            return None
        ph = photos[view]
        sign = 1.0 if view == "front" else -1.0
        x, z = pos[:, 0], pos[:, 2]
        s = np.where(x > 0, 1, -1)
        k = np.clip(np.round(z / step).astype(int), 0, kmax - 1)
        fs = mapping.f(view, z)
        ri = np.clip(np.round(fs * (len(ph.rows) - 1)).astype(int), 0, len(ph.rows) - 1)
        al, ar, ll, lr = spans[view]
        out = np.zeros(pos.shape[0], dtype=np.float32)
        for mids, left, right, reach, below in ((arm_mids, al, ar, 0.06, None), (leg_mids, ll, lr, 0.07, top)):
            mm = np.where(s > 0, mids[1][k], mids[-1][k])
            near = ~np.isnan(mm) & (np.abs(x - np.nan_to_num(mm)) < reach)
            if below is not None:
                near &= z < below
            # The photo's span on the limb's own side.
            photo_mid = np.where(s * sign > 0, right[ri], left[ri])
            ok = near & ~np.isnan(photo_mid) & (out == 0)
            out[ok] = sign * photo_mid[ok] - mm[ok] / H * ph.hpx
        return out
    return fix


def hair_cap(body, lm, spec):
    """His own hair: the head's surface above the brows (and behind, down
    to the ears), lifted off it, fuller on top, a little uneven: painted
    from the photos it shows his curls and grey."""
    eyes = lm.get("eyes", body.floor + body.height * 0.93)
    mouth = lm.get("mouth", eyes - 0.07)
    src = body.obj
    deps = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(src.evaluated_get(deps))
    mesh.transform(src.matrix_world)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bpy.data.meshes.remove(mesh)
    bm.verts.ensure_lookup_table()
    face_y = min(c.y for c in body.co) + 0.06
    # Behind the ears: the hair comes down to the nape there; beside and
    # over them it stops above them.
    ear_ys = [body.co[i].y for i in range(len(body.co)) if body.top_group[i] == "ears"]
    ear_back = (max(ear_ys) + 0.008) if ear_ys else 0.02
    ear_top = max([body.co[i].z for i in range(len(body.co)) if body.top_group[i] == "ears"] or [eyes])
    keep = set()
    for v in bm.verts:
        g = body.top_group[v.index] if v.index < len(body.top_group) else ""
        if g not in ("head", "scalp"):
            continue
        c = v.co
        front = c.y < face_y
        if (c.z > eyes + spec.get("brow", 0.035)) or (not front and c.z > ear_top + 0.005) \
                or (c.y > ear_back and c.z > mouth - 0.01):
            keep.add(v.index)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context="VERTS")
    bm.normal_update()
    rnd = __import__("random").Random(4)
    for v in bm.verts:
        up = max(0.0, min(1.0, (v.co.z - eyes) / 0.12))
        v.co += v.normal * (spec.get("lift", 0.01) + spec.get("volume", 0.022) * up + 0.004 * rnd.random())
    mat = bpy.data.materials.new("hair_cap")
    obj = clothes.new_object("hair", bm, mat)
    clothes.bind(obj, body.obj)
    return obj
