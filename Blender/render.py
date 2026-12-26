"""Render a studio portrait from the saved model library, without saving changes."""
import bpy
from mathutils import Vector, Matrix
import sys

scene = bpy.context.scene
driving = '--kart' in sys.argv
heights = ({'Mouse0':1.03, 'Hat1':3.55, 'Kart0':0} if driving else
           {'Mouse0':0, 'Hat1':2.52, 'Tool1':.87, 'Pack':.88})
for obj in list(scene.objects):
    obj.hide_render = True
for key, height in heights.items():
    parts = bpy.data.collections[key].objects
    delta = Vector((0,0,height)) - parts['Hull_'+key].location
    for part in parts:
        part.hide_render = False
        part.location += delta
        if key == 'Tool1':
            part.location.xy = (.82,-.43)
            part.rotation_euler = (Matrix.Rotation(.31,3,'Y') @ Matrix.Rotation(.13,3,'X')).to_euler()
        elif key == 'Pack':
            part.location.y = .61

bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-0.01))
mat = bpy.data.materials.new('Studio')
mat.diffuse_color = (.19,.33,.52,1)
bpy.context.object.data.materials.append(mat)
def aim(obj):
    obj.rotation_euler = (Vector((0,-.52,1.94) if driving else (.23,0,1.51))-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(7,-9,5.5) if driving else (2,-11,4.2))
scene.camera = bpy.context.object
aim(scene.camera)
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 7.55 if driving else 5.2
scene.world = bpy.data.worlds.new('Softbox')
scene.world.color = (.54,.62,.82)
for pos, color, watts in [((-3,-4,8),(1,.81,.65),1050),((4,-4,5),(.74,.87,1),480),((1,4,6),(1,.78,.62),1350)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp = bpy.context.object
    lamp.data.energy = watts
    lamp.data.color = color
    lamp.data.size = 4
    aim(lamp)
scene.render.engine = 'CYCLES'
scene.view_settings.look = 'AgX - Medium High Contrast'
scene.cycles.samples = 32
scene.cycles.use_denoising = False
scene.render.resolution_x = 1400
scene.render.resolution_y = 1050
scene.render.resolution_percentage = 100
scene.render.filepath = '//../Galerie/Studio.png' if driving else '//../Galerie/Schicht.png'
bpy.ops.render.render(write_still=True)
