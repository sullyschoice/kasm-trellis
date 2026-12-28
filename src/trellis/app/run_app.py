"""Starts the TRELLIS.2 app with fixes for running out of GPU memory after the 3D model is generated.

CuMesh (hole filling, simplifying, GLB export) takes GPU memory directly from the driver, so it can't use
memory that PyTorch has finished with but still holds. The app doesn't release it before those steps.
"""
import os
import runpy
import sys

# The app sets these too, but they have to be set before PyTorch and OpenCV are loaded
os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"
os.environ["PYTORCH_CUDA_ALLOC_CONF"] = "expandable_segments:True"
APP_DIR = "/opt/trellis/TRELLIS.2"
sys.path.insert(0, APP_DIR)

import cumesh
import torch
from trellis2.representations.mesh.base import Mesh


def release_memory_first(cls, name):
    original = getattr(cls, name)

    def wrapper(*args, **kwargs):
        torch.cuda.empty_cache()
        return original(*args, **kwargs)

    setattr(cls, name, wrapper)


release_memory_first(cumesh.CuMesh, "init")
release_memory_first(cumesh.cuBVH, "__init__")

fill_holes = Mesh.fill_holes


def fill_holes_if_possible(self, *args, **kwargs):
    # Small holes are better than losing the whole result
    try:
        fill_holes(self, *args, **kwargs)
    except RuntimeError as error:
        if "out of memory" not in str(error):
            raise
        print("Not enough GPU memory to fill small holes in the model, so that step was skipped.", flush=True)


Mesh.fill_holes = fill_holes_if_possible

if torch.cuda.is_available():
    free, total = (n / 1024**3 for n in torch.cuda.mem_get_info())
    print(f"GPU: {torch.cuda.get_device_name()}, {free:.1f} GB of {total:.1f} GB memory free", flush=True)
    if free < 22:
        print("TRELLIS.2 needs about 24 GB. If it runs out of memory, choose resolution 512 "
              "or close other programs that use this GPU.", flush=True)

runpy.run_path(os.path.join(APP_DIR, "app.py"), run_name="__main__")
