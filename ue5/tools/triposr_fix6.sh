#!/bin/bash
set -x
P=/opt/ai/t2/bin/python
uv pip install --python $P 'numpy<2'
cd /opt/ai/TripoSR
source /opt/ai/t2/bin/activate
rm -rf /opt/ai/triposr_out
PYTORCH_CUDA_ALLOC_CONF=expandable_segments:True python run.py /opt/ai/football_wan.png --output-dir /opt/ai/triposr_out --model-save-format glb --pretrained-model stabilityai/TripoSR > /root/triposr_final.log 2>&1
echo RC=$? >> /root/triposr_final.log
ls -l /opt/ai/triposr_out >> /root/triposr_final.log 2>&1
