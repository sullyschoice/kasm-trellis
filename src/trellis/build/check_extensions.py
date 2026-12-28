"""Fails the build if a compiled extension is missing or doesn't match the installed PyTorch.

The packages themselves can't be imported here: FlexGEMM needs a GPU as soon as it is imported.
Loading the compiled libraries directly still catches missing symbols.
"""
import glob
import importlib.machinery
import importlib.util
import os
import sysconfig

os.environ["OPENCV_IO_ENABLE_OPENEXR"] = "1"

import cv2
import flash_attn  # noqa: F401
import torch
from transformers import DINOv3ViTModel  # noqa: F401

site = sysconfig.get_paths()["platlib"]
for package in ["_nvdiffrast_c", "cumesh/_C", "cumesh/_cubvh", "flex_gemm/kernels/cuda", "o_voxel/_C", "nvdiffrec_render/renderutils/_C"]:
    files = glob.glob(f"{site}/{package}.*so")
    assert len(files) == 1, f"{package}: expected one library, found {files}"
    name = package.split("/")[-1]
    loader = importlib.machinery.ExtensionFileLoader(name, files[0])
    try:
        loader.create_module(importlib.util.spec_from_file_location(name, files[0], loader=loader))
    except ImportError as error:
        # nvdiffrec links to the NVIDIA driver, which only exists on a machine with a GPU
        if "libcuda.so.1" not in str(error):
            raise
        print(package, "built (needs the NVIDIA driver to load)")
    else:
        print(package, "OK")
print("Extensions match PyTorch", torch.__version__)

lighting = glob.glob("/opt/trellis/TRELLIS.2/assets/hdri/*.exr")
assert lighting and all(cv2.imread(f, cv2.IMREAD_UNCHANGED) is not None for f in lighting), "OpenCV can't read the .exr lighting files"
print("Lighting files OK:", len(lighting))
