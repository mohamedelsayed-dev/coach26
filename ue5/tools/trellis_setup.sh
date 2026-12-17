#!/bin/bash
set -x
export CUDA_HOME=/usr/local/cuda
export PATH=$CUDA_HOME/bin:$PATH
mkdir -p /opt/ai
uv venv /opt/ai/t2 --python 3.10
P=/opt/ai/t2/bin/python
uv pip install --python $P torch==2.6.0 torchvision==0.21.0 --index-url https://download.pytorch.org/whl/cu124
uv pip install --python $P imageio imageio-ffmpeg tqdm easydict opencv-python-headless ninja trimesh transformers tensorboard pandas lpips zstandard kornia timm
uv pip install --python $P "git+https://github.com/EasternJournalist/utils3d.git@9a4eb15e4021b67b12c460c7057d642626897ec8"
uv pip install --python $P xformers --index-url https://download.pytorch.org/whl/cu124
cd /tmp && rm -rf nvdiffrast CuMesh FlexGEMM o-voxel
git clone -b v0.4.0 https://github.com/NVlabs/nvdiffrast.git
uv pip install --python $P /tmp/nvdiffrast --no-build-isolation
git clone https://github.com/JeffreyXiang/CuMesh.git --recursive
uv pip install --python $P /tmp/CuMesh --no-build-isolation
cp -r /opt/ai/TRELLIS.2/o-voxel /tmp/o-voxel
uv pip install --python $P /tmp/o-voxel --no-build-isolation
$P -c "import torch, nvdiffrast, o_voxel; print(\"T2_OK\", torch.__version__, torch.cuda.is_available())"
echo TRELLIS_DEPS_DONE
