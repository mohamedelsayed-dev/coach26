import os
os.environ['OPENCV_IO_ENABLE_OPENEXR'] = '1'
os.environ['PYTORCH_CUDA_ALLOC_CONF'] = 'expandable_segments:True'
os.environ.setdefault('ATTN_BACKEND', 'xformers')
from PIL import Image
import torch, o_voxel
from trellis2.pipelines import Trellis2ImageTo3DPipeline

print('loading pipeline', flush=True)
pipeline = Trellis2ImageTo3DPipeline.from_pretrained('microsoft/TRELLIS.2-4B')
pipeline.cuda()
print('pipeline ready', flush=True)

image = Image.open('/opt/ai/football_wan.png').convert('RGB')
print('running image-to-3d', flush=True)
mesh = pipeline.run(image)[0]
mesh.simplify(16777216)
print('mesh generated', flush=True)

glb = o_voxel.postprocess.to_glb(
    vertices=mesh.vertices, faces=mesh.faces, attr_volume=mesh.attrs,
    coords=mesh.coords, attr_layout=mesh.layout, voxel_size=mesh.voxel_size,
    aabb=[[-0.5, -0.5, -0.5], [0.5, 0.5, 0.5]],
    decimation_target=60000, texture_size=1024, remesh=True, remesh_band=1,
    remesh_project=0, verbose=True)
glb.export('/opt/ai/football.glb', extension_webp=False)
print('TRELLIS_GLB_DONE', flush=True)
