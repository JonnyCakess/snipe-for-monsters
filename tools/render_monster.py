#!/usr/bin/env python3
"""one monster, see-through background, from the front a little to the side. usage: render_monster.py OUT.png MODEL.glb [size]"""
import bpy, sys, math, mathutils
out, glb = sys.argv[1:3]; size = int(sys.argv[3]) if len(sys.argv) > 3 else 900
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=glb)
sc = bpy.context.scene; ob = [o for o in sc.objects if o.type == 'MESH']; bpy.context.view_layer.update()
P = [o.matrix_world @ mathutils.Vector(c) for o in ob for c in o.bound_box]
lo = mathutils.Vector([min(p[i] for p in P) for i in range(3)]); hi = mathutils.Vector([max(p[i] for p in P) for i in range(3)]); mid = (lo + hi) / 2; r = (hi - lo).length / 2
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 70
import os
sgn = float(os.environ.get('FRONT', '-1')); a = math.radians(22)
d = mathutils.Vector((math.sin(a), sgn * math.cos(a), 0.16)).normalized(); cam.location = mid + d * r * 4.3; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
def sun(e, rot): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = e; l.data.angle = .3; l.rotation_euler = rot; sc.collection.objects.link(l)
sun(4.2, (math.radians(50), 0, math.radians(35 if sgn < 0 else 215))); sun(1.6, (math.radians(65), 0, math.radians(-50 if sgn < 0 else 130)))
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.75, .82, 1, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .75
sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.cycles.use_denoising = False; sc.view_settings.view_transform = 'Standard'
sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = size; sc.render.image_settings.color_mode = 'RGBA'; sc.render.filepath = out; bpy.ops.render.render(write_still=True)
