#!/bin/bash
set -x
mkdir -p /opt/ai
cd /opt/ai
uv venv /opt/ai/venv --python 3.12
source /opt/ai/venv/bin/activate
uv pip install --python /opt/ai/venv/bin/python torch torchvision --index-url https://download.pytorch.org/whl/cu129
uv pip install --python /opt/ai/venv/bin/python diffusers transformers accelerate safetensors imageio imageio-ffmpeg ftfy regex huggingface_hub pillow numpy
python -c "import torch; print(\"TORCH\", torch.__version__, torch.cuda.is_available(), torch.cuda.get_device_name(0))"
echo AI_SETUP_DONE
