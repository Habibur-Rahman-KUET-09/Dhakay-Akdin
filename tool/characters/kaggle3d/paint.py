"""Runs on a Kaggle notebook with a GPU (kaggle3d.yml with script "paint"):
a trial of Hunyuan3D-Paint against the game's own painting (photo_fit.py,
from the three cartoon views). Each NAME's AI shape, as the game already
has it (made/<name>.hunyuan3d-2mv.0.glb on the characters branch), cleaned
and brought to about the game's number of faces, is painted by the model
from the front cartoon view (tool/characters/ref/<name>_front.png), and
left as <name>.paint.glb in the output for the workflow to fetch. NAMES
and REPO are written in by the workflow.
"""
import io
import os
import subprocess
import sys
import urllib.request

NAMES = "__NAMES__".split()
REPO = "__REPO__"
REF = f"https://raw.githubusercontent.com/{REPO}/main/tool/characters/ref"
MADE = f"https://raw.githubusercontent.com/{REPO}/characters/made"
OUT = "/kaggle/working"
H3D = "/kaggle/tmp/h3d"
# About the game's own (45000): finer is not seen on a phone.
FACES = 45000


def sh(cmd, check=True):
    print("+", cmd, flush=True)
    return subprocess.run(cmd, shell=True, check=check).returncode


def fetch(url):
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


sh(f"git clone -q --depth 1 https://github.com/Tencent/Hunyuan3D-2.git {H3D}")
# As shape.py: transformers 4.4x for the encoders' saved names.
sh("pip install -q 'transformers==4.46.3' 'diffusers==0.31.0' accelerate trimesh einops omegaconf rembg onnxruntime "
   "pymeshlab pygltflib xatlas pybind11 ninja opencv-python-headless")
# The painter's two compiled parts: the rasterizer (CUDA) and the mesh
# inpainter (C++; it has a slower Python stand-in if this fails).
sh(f"cd {H3D}/hy3dgen/texgen/custom_rasterizer && pip install -q --no-build-isolation .")
sh(f"cd {H3D}/hy3dgen/texgen/differentiable_renderer && python3 setup.py build_ext --inplace", check=False)
sys.path.insert(0, H3D)

import torch  # noqa: E402
import trimesh  # noqa: E402
from PIL import Image  # noqa: E402
from hy3dgen.rembg import BackgroundRemover  # noqa: E402
from hy3dgen.shapegen import DegenerateFaceRemover, FaceReducer, FloaterRemover  # noqa: E402
from hy3dgen.texgen import Hunyuan3DPaintPipeline  # noqa: E402

paint = Hunyuan3DPaintPipeline.from_pretrained("tencent/Hunyuan3D-2")
rembg = BackgroundRemover()

for name in NAMES:
    try:
        shape = os.path.join("/kaggle/tmp", f"{name}.glb")
        with open(shape, "wb") as f:
            f.write(fetch(f"{MADE}/{name}.hunyuan3d-2mv.0.glb"))
        front = rembg(Image.open(io.BytesIO(fetch(f"{REF}/{name}_front.png"))).convert("RGB"))
    except Exception as e:
        print(name, "missing:", e, flush=True)
        continue
    mesh = trimesh.load(shape, force="mesh")
    mesh = FloaterRemover()(mesh)
    mesh = DegenerateFaceRemover()(mesh)
    mesh = FaceReducer()(mesh, max_facenum=FACES)
    print(name, "faces", len(mesh.faces), flush=True)
    try:
        painted = paint(mesh, image=front)
    except Exception as e:
        print(name, "paint failed:", e, flush=True)
        torch.cuda.empty_cache()
        continue
    path = os.path.join(OUT, f"{name}.paint.glb")
    painted.export(path)
    print(name, "->", path, os.path.getsize(path), flush=True)
    torch.cuda.empty_cache()
