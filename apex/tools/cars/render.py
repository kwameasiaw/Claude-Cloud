"""render.py glb out.png view[,view...] paint_hex  -- quick Cycles contact sheet"""
import bpy,sys,math,numpy as np
from mathutils import Vector
a=sys.argv[1:]; glb,out,views,col=a[0],a[1],a[2].split(','),a[3]; res=(int(a[4]),int(a[5])) if len(a)>5 else (800,450); spp=int(a[6]) if len(a)>6 else 24
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb); S=bpy.context.scene
c=[int(col[i:i+2],16)/255 for i in(0,2,4)]; c=[x**2.2 for x in c]
for m in bpy.data.materials:
    if not m.use_nodes: continue
    b=m.node_tree.nodes.get('Principled BSDF'); 
    if not b: continue
    n=m.name
    if n=='paint': b.inputs['Base Color'].default_value=(*c,1); b.inputs['Metallic'].default_value=.35; b.inputs['Roughness'].default_value=.3; b.inputs['Coat Weight'].default_value=1; b.inputs['Coat Roughness'].default_value=.02
    if n=='lens': b.inputs['Transmission Weight'].default_value=1; b.inputs['Base Color'].default_value=(1,1,1,1); b.inputs['IOR'].default_value=1.05
    if n in('drl','tail'): b.inputs['Emission Color'].default_value=(1,1,1,1) if n=='drl' else (1,.02,.02,1); b.inputs['Emission Strength'].default_value=6 if n=='drl' else 3
    if n=='carbon': b.inputs['Coat Weight'].default_value=.8
w=bpy.data.worlds.new('w'); S.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.10,.105,.115,1)
def area(loc,size,e,sy=None):
    l=bpy.data.lights.new('a','AREA'); l.energy=e; l.shape='RECTANGLE'; l.size=size; l.size_y=sy or size; o=bpy.data.objects.new('a',l); S.collection.objects.link(o); o.location=loc; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
area((0,0,6),3,500,8); area((6,3,2.5),1,220,5); area((-6,-3,2.5),1,220,5); area((-5,4,3),1.2,160,4); area((5,-4,3),1.2,160,4)
bpy.ops.mesh.primitive_plane_add(size=60); f=bpy.context.object; m=bpy.data.materials.new('f'); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(.16,.16,.17,1); b.inputs['Roughness'].default_value=.45; f.data.materials.append(m)
S.render.engine='CYCLES'; S.cycles.samples=spp; S.cycles.use_denoising=True; S.render.resolution_x,S.render.resolution_y=res; S.view_settings.view_transform='AgX'; S.cycles.max_bounces=5
# blender after import: forward = +Y (gltf -Z), left = -X
V={'f34':((-3.9,5.4,1.25),42),'side':((-7.4,0,.9),38),'r34':((-3.6,-5.6,1.5),42),'front':((0,7.6,.9),38),'rear':((0,-7.6,1.0),38),'top':((-.01,0,9),32),'f34r':((3.9,5.4,1.25),42),'low':((-2.6,5.4,.7),40)}
cam=bpy.data.cameras.new('c'); co=bpy.data.objects.new('c',cam); S.collection.objects.link(co); S.camera=co; ims=[]
for i,v in enumerate(views):
    loc,f=V[v]; co.location=loc; cam.lens=f; cam.sensor_width=36; co.rotation_euler=(Vector((0,0,.55 if v!='top' else 0))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    if v=='top': co.rotation_euler=(0,0,math.pi/2)
    S.render.filepath=out+f'.{i}.png'; bpy.ops.render.render(write_still=True); ims.append(out+f'.{i}.png')
from PIL import Image
I=[Image.open(x).convert('RGB') for x in ims]; k=2 if len(I)>1 else 1; W=Image.new('RGB',(res[0]*k,res[1]*math.ceil(len(I)/k)))
for i,im in enumerate(I): W.paste(im,(i%k*res[0],i//k*res[1]))
W.save(out,quality=90)
import os; [os.remove(x) for x in ims]
