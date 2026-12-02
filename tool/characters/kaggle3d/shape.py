"""Runs on a Kaggle notebook with a GPU (kaggle3d.yml pushes it): makes each
NAME's 3D shape with Hunyuan3D-2mv from its cartoon views, read from the
game's public repository (tool/characters/ref/<name>_{front,side,back}.png),
and leaves <name>.hunyuan3d-2mv.0.glb in the output for the workflow to
fetch. NAMES and REPO are written in by the workflow.
"""
import io
import os
import subprocess
import sys
import urllib.request

NAMES = "__NAMES__".split()
# Other tries of the same views: each seed's shape as its own file
# (<name>.hunyuan3d-2mv.s<seed>.glb; the first make's seed, 1234, keeps
# the old name .0), to pick the cleanest. And how finely it is made.
SEEDS = [int(x) for x in "__SEEDS__".split()] or [1234]
OCTREE = int("__OCTREE__" or 380)
REPO = "__REPO__"
RAW = f"https://raw.githubusercontent.com/{REPO}/main/tool/characters/ref"
OUT = "/kaggle/working"


def sh(cmd):
    print("+", cmd, flush=True)
    subprocess.run(cmd, shell=True, check=True)


sh("git clone -q --depth 1 https://github.com/Tencent/Hunyuan3D-2.git /kaggle/tmp/h3d")
# The model's image encoder was saved with transformers 4.4x's names for
# DINOv2 (attention.attention.key); 5.x renamed them (q_proj): pin it.
sh("pip install -q 'transformers==4.46.3' 'diffusers==0.31.0' accelerate trimesh einops omegaconf rembg onnxruntime "
   "scikit-image pymeshlab pygltflib opencv-python-headless")
sys.path.insert(0, "/kaggle/tmp/h3d")

import torch  # noqa: E402
from PIL import Image  # noqa: E402
from hy3dgen.rembg import BackgroundRemover  # noqa: E402
from hy3dgen.shapegen import Hunyuan3DDiTFlowMatchingPipeline  # noqa: E402

pipe = Hunyuan3DDiTFlowMatchingPipeline.from_pretrained(
    "tencent/Hunyuan3D-2mv", subfolder="hunyuan3d-dit-v2-mv", use_safetensors=True, device="cuda")
rembg = BackgroundRemover()


def view(name, v):
    try:
        with urllib.request.urlopen(f"{RAW}/{name}_{v}.png", timeout=60) as r:
            img = Image.open(io.BytesIO(r.read())).convert("RGB")
    except Exception as e:
        print(name, v, "missing:", e)
        return None
    return rembg(img)


for name in NAMES:
    images = {}
    for v, key in (("front", "front"), ("side", "left"), ("back", "back")):
        img = view(name, v)
        if img is not None:
            images[key] = img
    if "front" not in images:
        print(name, "no front view: skipped")
        continue
    for seed in SEEDS:
        for octree in (OCTREE, 380):
            try:
                mesh = pipe(image=images, num_inference_steps=50, octree_resolution=octree, num_chunks=20000,
                            generator=torch.manual_seed(seed), output_type="trimesh")[0]
                break
            except Exception as e:
                # Too fine for the GPU's memory: the usual fineness.
                print(name, seed, octree, "failed:", e, flush=True)
                torch.cuda.empty_cache()
                mesh = None
        if mesh is None:
            continue
        tag = "0" if seed == 1234 and OCTREE == 380 else "s%d" % seed
        path = os.path.join(OUT, f"{name}.hunyuan3d-2mv.{tag}.glb")
        mesh.export(path)
        print(name, seed, "->", path, os.path.getsize(path), flush=True)
        torch.cuda.empty_cache()
