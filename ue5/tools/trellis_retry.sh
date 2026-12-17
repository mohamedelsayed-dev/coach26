#!/bin/bash
set -x
export CUDA_HOME=/usr/local/cuda
export PATH=$CUDA_HOME/bin:$PATH
P=/opt/ai/t2/bin/python
ls /usr/local/cuda/include/cusparse.h
uv pip install --python $P /tmp/nvdiffrast --no-build-isolation
uv pip install --python $P /tmp/o-voxel --no-build-isolation
$P -c 'import torch, nvdiffrast, o_voxel; print("T2_OK", torch.__version__, torch.cuda.is_available())'
echo TRELLIS_RETRY_DONE
