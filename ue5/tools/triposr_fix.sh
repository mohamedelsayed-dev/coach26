#!/bin/bash
set -x
P=/opt/ai/t2/bin/python
uv pip install --python $P rembg onnxruntime
cd /opt/ai/TripoSR
source /opt/ai/t2/bin/activate
PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True python run.py /opt/ai/football_wan.png --output-dir /opt/ai/triposr_out --model-save-format glb --pretrained-model /opt/ai/triposr_model.ckpt
ls -l /opt/ai/triposr_out
echo TRIPOSR_RUN_DONE
