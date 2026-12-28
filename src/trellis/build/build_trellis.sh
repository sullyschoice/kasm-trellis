#!/usr/bin/env bash
# Builds TRELLIS.2 and its CUDA extensions into /opt/trellis (runs in the build stage only).
# Follows https://github.com/microsoft/TRELLIS.2 setup.sh, with these differences:
#   - PyTorch 2.7.1 + CUDA 12.8 instead of 2.6.0 + 12.4, so RTX 50 series cards work too
#   - transformers is pinned to 4.x
#   - regular Pillow instead of pillow-simd
# Sources are pinned to commits so a rebuild can't pick up unreviewed changes.
# Usage: build_trellis.sh packages|extensions|finish (separate steps, so Docker can cache them)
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

export VIRTUAL_ENV=/opt/trellis/venv
export PATH=$VIRTUAL_ENV/bin:$PATH

fetch() { # url commit dir
    git init -q "$3"
    git -C "$3" fetch -q --depth 1 "$1" "$2"
    git -C "$3" checkout -q FETCH_HEAD
    git -C "$3" submodule update -q --init --recursive --depth 1
}

if [ "$1" = packages ]; then
apt-get update
apt-get install -y --no-install-recommends git ca-certificates build-essential libjpeg-dev

mkdir -p /opt/trellis
fetch https://github.com/microsoft/TRELLIS.2.git $TRELLIS_COMMIT /opt/trellis/TRELLIS.2
uv venv --python 3.10 --python-preference only-managed /opt/trellis/venv

uv pip install torch==2.7.1 torchvision==0.22.1 --index-url https://download.pytorch.org/whl/cu128
# opencv has to stay on 4.x: the 5.x packages can't read the .exr lighting files the app loads at startup
uv pip install setuptools==78.1.0 wheel==0.48.0 ninja==1.13.2 numpy==2.2.6 scipy==1.15.3 \
    imageio==2.38.0 imageio-ffmpeg==0.8.2 tqdm==4.70.2 easydict==1.15 opencv-python-headless==4.12.0.88 \
    trimesh==5.2.6 transformers==4.57.3 tokenizers==0.22.2 huggingface-hub==0.36.2 safetensors==0.8.0 \
    gradio==6.0.1 gradio-client==2.0.0 fastapi==0.162.5 starlette==0.52.1 pydantic==2.12.4 \
    pandas==2.3.3 lpips==0.1.4 zstandard==0.25.0 kornia==0.8.2 timm==1.0.32 pillow==12.3.0 einops==0.8.2 \
    triton==3.3.1 moderngl==5.13.0 \
    "git+https://github.com/EasternJournalist/utils3d.git@${UTILS3D_COMMIT}"
uv pip install --no-deps "https://github.com/Dao-AILab/flash-attention/releases/download/v2.8.3/flash_attn-2.8.3+cu12torch2.7cxx11abiTRUE-cp310-cp310-linux_x86_64.whl"

fi

if [ "$1" = extensions ]; then
mkdir -p /ext && cd /ext
git clone -q -b v0.4.0 --depth 1 https://github.com/NVlabs/nvdiffrast.git
fetch https://github.com/JeffreyXiang/nvdiffrec.git $NVDIFFREC_COMMIT nvdiffrec
fetch https://github.com/JeffreyXiang/CuMesh.git $CUMESH_COMMIT CuMesh
fetch https://github.com/JeffreyXiang/FlexGEMM.git $FLEXGEMM_COMMIT FlexGEMM
cp -r /opt/trellis/TRELLIS.2/o-voxel o-voxel
# --no-deps: o-voxel would otherwise fetch and compile CuMesh again, unpinned
uv pip install plyfile==1.1.5
for ext in nvdiffrast nvdiffrec CuMesh FlexGEMM o-voxel; do
    uv pip install --no-build-isolation --no-deps ./$ext
done

fi

if [ "$1" = finish ]; then
cd /ext
# Licenses that have to accompany the compiled components
mkdir -p /opt/trellis/licenses
cp /opt/trellis/TRELLIS.2/LICENSE /opt/trellis/licenses/TRELLIS.2.txt
cp nvdiffrast/LICENSE.txt /opt/trellis/licenses/nvdiffrast.txt
cp nvdiffrec/LICENSE.txt /opt/trellis/licenses/nvdiffrec.txt
cp CuMesh/LICENSE /opt/trellis/licenses/CuMesh.txt
cp FlexGEMM/LICENSE /opt/trellis/licenses/FlexGEMM.txt

python /build/check_extensions.py

rm -rf /opt/trellis/TRELLIS.2/.git
mkdir -p /root/.flex_gemm
fi
