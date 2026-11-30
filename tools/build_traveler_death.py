"""Run inline through live Blender MCP in safe mode.
Create C:/Users/User/rpg-stage/traveler-combat-v1/frames before setup().
Run setup(), render_death_direction(0..7), then save_animation().
Only the independent combat copy is saved. The reference stays read-only.
"""
import bpy, math
from mathutils import Euler, Vector
POSES=[(0,-10.5,21,1),(8,-26,48,.9),(24,-48,84,.65),(52,-34,56,.35),(78,-12,22,.1),(88,-2,8,0),(85,-2,6,0),(87,-2,6,0)]
def aim(name, target):
    rig=bpy.data.objects['Rig']
    pb=rig.pose.bones[name]
    target=rig.matrix_world.inverted() @ target
    delta=(pb.tail-pb.head).rotation_difference(target-pb.head)
    mat=delta.to_matrix().to_4x4() @ pb.matrix
    mat.translation=pb.head
    pb.matrix=mat
    bpy.context.view_layer.update()
def mesh_min(names):
    minimum=999
    deps=bpy.context.evaluated_depsgraph_get()
    for name in names:
        ob=bpy.data.objects[name]
        ev=ob.evaluated_get(deps)
        mesh=ev.to_mesh()
        minimum=min(minimum,min((ev.matrix_world @ v.co).z for v in mesh.vertices))
        ev.to_mesh_clear()
    return minimum
def death_pose(index,direction):
    lean,thigh,knee,guard=POSES[index]
    release=1-guard
    rotations={'hips':(3,0,0),'chest':(4,0,0),'head':(-5,12*release,12*release),
     'thighR':(thigh+8*release,-8*release,-4+31*release),'shinR':(knee+9*release,0,0),'footR':(-thigh-knee,0,3),
     'thighL':(thigh+2,8*release,4-36*release),'shinL':(knee-2,0,0),'footL':(-thigh-knee,0,-3),
     'uarmR':(-8-26*release,14+8*release,-4+18*release),'larmR':(-50+38*release,0,0),'handR':(-10,14,-10),
     'uarmL':(-5-34*release,10,10-25*release),'larmL':(-40+30*release,0,0),'handL':(-6,0,-8)}
    rig=bpy.data.objects['Rig']
    for pb in rig.pose.bones:
        pb.location=(0,0,0); pb.scale=(1,1,1); pb.rotation_mode='QUATERNION'
        pb.rotation_quaternion=Euler(tuple(math.radians(a) for a in rotations.get(pb.name,(0,0,0))),'XYZ').to_quaternion()
    rt=bpy.data.objects['ROOT']
    rt.rotation_euler=(math.radians(lean),0,math.radians(45*direction))
    yaw=Euler((0,0,math.radians(45*direction)))
    rt.location=Vector((0,.63*math.sin(math.radians(lean)),0)); rt.location.rotate(yaw)
    bpy.context.view_layer.update()
    rt.location.z-=mesh_min(['Boots','Legs','Head','Top','Shorts','HairShell','HairLocks','HairV2Locks'])-.001
    bpy.context.view_layer.update()
    if index>=3:
        forward=Vector((0,-1,0)); forward.rotate(yaw)
        for side, sign in [('R',-1),('L',1)]:
            upper=rig.pose.bones['uarm'+side]; lower=rig.pose.bones['larm'+side]
            p=rig.matrix_world @ upper.head
            outward=Vector((sign,0,0)); outward.rotate(yaw)
            wrist=p+outward*.075+forward*(.065 if side=='R' else .09)
            wrist.z=max(.055,p.z-.18)
            axis=wrist-p; d=min(axis.length,upper.length+lower.length-.001); axis.normalize()
            wrist=p+axis*d
            pole=outward-axis*outward.dot(axis); pole.normalize()
            a=(upper.length**2-lower.length**2+d*d)/(2*d)
            elbow=p+axis*a+pole*math.sqrt(max(0,upper.length**2-a*a))
            aim('uarm'+side,elbow); aim('larm'+side,wrist)
            hand=rig.pose.bones['hand'+side]
            aim('hand'+side,rig.matrix_world @ hand.head+forward*.065+outward*.012)
        # Include hands, fingers, sleeves and scarf in the floor audit.
        correction=max(0,.001-mesh_min(['Arms','Sleeves','Scarf','ScarfTip']))
        rt.location.z+=correction
        bpy.context.view_layer.update()
    bpy.data.objects['Sword'].hide_render=index>=3
    if 'DroppedSword' in bpy.data.objects:
        sw=bpy.data.objects['DroppedSword']; sw.hide_render=index<3
        sw.rotation_euler=(0,0,math.radians(45*direction+10))
        sw.location=Vector((-.48,-.08,.001)); sw.location.rotate(yaw)
        sw.location.z+=.001-mesh_min(['DroppedSword'])
        if index==3: sw.location.z+=.11
        if index==4: sw.location.z+=.035
        bpy.context.view_layer.update()
def make_dropped_sword():
    if 'DroppedSword' in bpy.data.objects: return
    original=bpy.data.objects['Sword']
    mesh=original.data.copy()
    centre=Vector((-.229,-.132,.525))
    tilt=Euler((math.radians(-16),0,0)).to_matrix()
    for v in mesh.vertices: v.co=tilt @ (v.co-centre)
    bottom=min(v.co.z for v in mesh.vertices)
    for v in mesh.vertices: v.co.z-=bottom
    sw=bpy.data.objects.new('DroppedSword',mesh)
    bpy.context.collection.objects.link(sw)
    for mod in original.modifiers:
        if mod.type=='SOLIDIFY':
            outline=sw.modifiers.new('Warm outline','SOLIDIFY')
            outline.thickness=mod.thickness
            outline.offset=mod.offset
            outline.use_flip_normals=mod.use_flip_normals
            outline.material_offset=mod.material_offset
            outline.material_offset_rim=mod.material_offset_rim
    sw.hide_render=True
def render_death_direction(direction):
    for index in range(8):
        death_pose(index,direction)
        bpy.context.scene.render.filepath='C:/Users/User/rpg-stage/traveler-combat-v1/frames/'+['s','se','e','ne','n','nw','w','sw'][direction]+'_death'+str(index)+'.png'
        bpy.ops.render.render(write_still=True)
    print('RENDERED DEATH V2',direction)

def setup():
    if bpy.data.is_dirty:
        raise RuntimeError("Save the currently open file before opening the reference")
    bpy.ops.wm.open_mainfile(filepath="C:/Users/User/rpg-stage/blender3d/traveler_v2.blend")
    for img in bpy.data.images:
        if img.source == 'FILE':
            img.filepath = bpy.path.abspath(img.filepath)
            if not img.packed_file:
                img.pack()
    bpy.context.scene.frame_set(11)
    bpy.data.objects['Rig'].animation_data_clear()
    bpy.context.scene.frame_start, bpy.context.scene.frame_end = 1, 8
    bpy.ops.wm.save_as_mainfile(filepath="C:/Users/User/rpg-stage/traveler-combat-v1/traveler-death.blend")
    make_dropped_sword()

def save_animation():
    for index in range(8):
        death_pose(index,0)
        for pb in bpy.data.objects['Rig'].pose.bones:
            pb.keyframe_insert(data_path="rotation_quaternion",frame=index+1)
            pb.keyframe_insert(data_path="location",frame=index+1)
        for name in ['ROOT','DroppedSword']:
            ob=bpy.data.objects[name]
            ob.keyframe_insert(data_path="location",frame=index+1)
            ob.keyframe_insert(data_path="rotation_euler",frame=index+1)
        for name in ['Sword','DroppedSword']:
            bpy.data.objects[name].keyframe_insert(data_path="hide_render",frame=index+1)
    bpy.context.scene.frame_set(1)
    bpy.ops.wm.save_as_mainfile(filepath="C:/Users/User/rpg-stage/traveler-combat-v1/traveler-death.blend")
