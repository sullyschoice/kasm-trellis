#!/usr/bin/env bash
# Builds TRELLIS.2 and its CUDA extensions into /opt/trellis (runs in the build stage only).
# Follows https://github.com/microsoft/TRELLIS.2 setup.sh, with these differences:
#   - PyTorch 2.7.1 + CUDA 12.8 instead of 2.6.0 + 12.4, so RTX 50 series cards work too
#   - transformers is pinned to 4.x
#   - regular Pillow instead of pillow-simd
# Sources are pinned to commits so a rebuild can't pick up unreviewed changes.
set -ex

TRELLIS_COMMIT=75fbf0183001ed9876c8dbb35de6b68552ee08bd
CUMESH_COMMIT=12289e1062f0603f2f0d0771b02e1395d247f26f
FLEXGEMM_COMMIT=6dd94a859c26ee8246888502eada3dd8ad85532e
NVDIFFREC_COMMIT=b296927cc7fd01c2ac1087c8065c4d7248f72da4
UTILS3D_COMMIT=9a4eb15e4021b67b12c460c7057d642626897ec8

# RTX 30, 40 and 50 series and their workstation/datacenter equivalents
export TORCH_CUDA_ARCH_LIST="${CUDA_ARCHS:-8.0;8.6;8.9;9.0;12.0}"
export CUDA_HOME=/usr/local/cuda
export LIBRARY_PATH=$CUDA_HOME/lib64/stubs
export MAX_JOBS=${MAX_JOBS:-4}
export UV_PYTHON_INSTALL_DIR=/opt/python UV_LINK_MODE=copy UV_NO_CACHE=1

apt-get update
apt-get install -y --no-install-recommends git ca-certificates build-essential libjpeg-dev

fetch() { # url commit dir
    git init -q "$3"
    git -C "$3" fetch -q --depth 1 "$1" "$2"
    git -C "$3" checkout -q FETCH_HEAD
    git -C "$3" submodule update -q --init --recursive --depth 1
}

mkdir -p /opt/trellis
fetch https://github.com/microsoft/TRELLIS.2.git $TRELLIS_COMMIT /opt/trellis/TRELLIS.2
uv venv --python 3.10 --python-preference only-managed /opt/trellis/venv
export VIRTUAL_ENV=/opt/trellis/venv
export PATH=$VIRTUAL_ENV/bin:$PATH

uv pip install torch==2.7.1 torchvision==0.22.1 --index-url https://download.pytorch.org/whl/cu128
uv pip install "setuptools<81" wheel ninja \
    imageio imageio-ffmpeg tqdm easydict opencv-python-headless trimesh "transformers==4.57.3" \
    gradio==6.0.1 pandas lpips zstandard kornia timm pillow einops \
    "git+https://github.com/EasternJournalist/utils3d.git@${UTILS3D_COMMIT}"
uv pip install --no-deps "https://github.com/Dao-AILab/flash-attention/releases/download/v2.8.3/flash_attn-2.8.3+cu12torch2.7cxx11abiTRUE-cp310-cp310-linux_x86_64.whl"

mkdir -p /ext && cd /ext
git clone -q -b v0.4.0 --depth 1 https://github.com/NVlabs/nvdiffrast.git
fetch https://github.com/JeffreyXiang/nvdiffrec.git $NVDIFFREC_COMMIT nvdiffrec
fetch https://github.com/JeffreyXiang/CuMesh.git $CUMESH_COMMIT CuMesh
fetch https://github.com/JeffreyXiang/FlexGEMM.git $FLEXGEMM_COMMIT FlexGEMM
cp -r /opt/trellis/TRELLIS.2/o-voxel o-voxel
# --no-deps: o-voxel would otherwise fetch and compile CuMesh again, unpinned
uv pip install plyfile
for ext in nvdiffrast nvdiffrec CuMesh FlexGEMM o-voxel; do
    uv pip install --no-build-isolation --no-deps ./$ext
done

# Licenses that have to accompany the compiled components
mkdir -p /opt/trellis/licenses
cp /opt/trellis/TRELLIS.2/LICENSE /opt/trellis/licenses/TRELLIS.2.txt
cp nvdiffrast/LICENSE.txt /opt/trellis/licenses/nvdiffrast.txt
cp nvdiffrec/LICENSE.txt /opt/trellis/licenses/nvdiffrec.txt
cp CuMesh/LICENSE /opt/trellis/licenses/CuMesh.txt
cp FlexGEMM/LICENSE /opt/trellis/licenses/FlexGEMM.txt

# Fails the build if anything the app imports is missing or built against another PyTorch.
# nvdiffrec needs the NVIDIA driver to load, so it can only be checked with a GPU.
cd /opt/trellis/TRELLIS.2
python - <<'PY'
import torch, flash_attn, nvdiffrast.torch, cumesh, flex_gemm, o_voxel, kornia, timm
from transformers import DINOv3ViTModel
print("Imports OK with PyTorch", torch.__version__)
PY

rm -rf /opt/trellis/TRELLIS.2/.git
mkdir -p /root/.flex_gemm
