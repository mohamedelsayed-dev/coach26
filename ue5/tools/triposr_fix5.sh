#!/bin/bash
set -x
P=/opt/ai/t2/bin/python
uv pip install --python $P 'transformers==4.35.0' 'trimesh==4.0.5' 'xatlas==0.0.9' 'moderngl==5.10.0' 'einops==0.7.0' 'omegaconf==2.3.0' 'Pillow==10.1.0'
cd /opt/ai/TripoSR
source /opt/ai/t2/bin/activate
PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True python run.py /opt/ai/football_wan.png --output-dir /opt/ai/triposr_out --model-save-format glb --pretrained-model stabilityai/TripoSR > /root/triposr_final.log 2>&1
echo RC=$? >> /root/triposr_final.log
ls -l /opt/ai/triposr_out >> /root/triposr_final.log 2>&1
