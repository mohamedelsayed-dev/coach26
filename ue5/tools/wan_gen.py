import torch, numpy as np, imageio
from diffusers import WanPipeline
print('loading', flush=True)
pipe = WanPipeline.from_pretrained('Wan-AI/Wan2.2-TI2V-5B-Diffusers', torch_dtype=torch.bfloat16)
pipe.enable_sequential_cpu_offload()
print('loaded', flush=True)
prompt = ('a soccer ball, white with black pentagon and hexagon panels, product photo, '
          'centred on a plain white background, soft studio lighting, sharp detail, no text')
out = pipe(prompt=prompt, height=320, width=576, num_frames=3, guidance_scale=5.0,
           num_inference_steps=25, generator=torch.Generator('cuda').manual_seed(7)).frames[0]
frame = np.array(out[0])
imageio.imwrite('/opt/ai/football_wan.png', (frame*255).astype('uint8') if frame.max() <= 1.0 else frame.astype('uint8'))
print('WAN_IMAGE_DONE', flush=True)
