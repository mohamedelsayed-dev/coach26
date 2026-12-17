#!/bin/bash
set -x
export CUDA_HOME=/usr/local/cuda
P=/opt/ai/t2/bin/python
cd /opt/ai
rm -rf TripoSR
git clone https://github.com/VAST-AI-Research/TripoSR.git
cd TripoSR
uv pip install --python $P -r requirements.txt
uv pip install --python $P -e .
curl -sL -o /opt/ai/triposr_model.ckpt https://huggingface.co/stabilityai/TripoSR/resolve/main/model.ckpt
ls -l /opt/ai/triposr_model.ckpt
echo TRIPOSR_SETUP_DONE
