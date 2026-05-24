import os
from omni.isaac.kit import SimulationApp
simulation_app = SimulationApp({"headless": True})

import omni.usd
import omni.client
from pxr import UsdGeom, Sdf, UsdPhysics, UsdShade
from omni.isaac.core.utils.nucleus import get_assets_root_path

def create_ur10(asset_dir_usd_path, ur10_dir_usd_path):
    os.makedirs('/root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10/Props/Materials', exist_ok=True)
    files = [
        "ur10.usd",
        "Props/long_gripper.usd",
        "Props/short_gripper.usd",
        "Props/ur10_base.usd",
        "Props/ur10_elbow.usd",
        "Props/ur10_forearm.usd",
        "Props/ur10_shoulder.usd",
        "Props/ur10_tool.usd",
        "Props/ur10_upper_arm.usd",
        "Props/ur10_wrist_1.usd",
        "Props/ur10_wrist_2.usd",
        "Props/ur10_wrist_3.usd",
        "Props/Materials/material_library.usd"
    ]
    for file_path in files:
        src = f"{asset_dir_usd_path}/{file_path}"
        dest = f"{ur10_dir_usd_path}/{file_path}"
        print(f"Copying {file_path} from S3 to local...")
        omni.client.copy(src, dest)

def create_ur10_mesh(asset_usd_path, ur10_mesh_usd_path):
    print(f"Creating ur10_mesh.usd at {ur10_mesh_usd_path} from {asset_usd_path}...")
    omni.client.copy(asset_usd_path, ur10_mesh_usd_path)
    omni.usd.get_context().open_stage(ur10_mesh_usd_path)
    stage = omni.usd.get_context().get_stage()
    edits = Sdf.BatchNamespaceEdit()
    # Create parent Xforms
    reparent_tasks = [
        # base_link
        ['/ur10/base_link/cylinder', 'geoms_xform'],
        ['/ur10/base_link/ur10_base', 'geoms_xform'],
        # shoulder_link
        ['/ur10/shoulder_link/cylinder', 'geoms_xform'],
        ['/ur10/shoulder_link/cylinder_0', 'geoms_xform'],
        ['/ur10/shoulder_link/ur10_shoulder', 'geoms_xform'],
        # upper_arm_link
        ['/ur10/upper_arm_link/cylinder', 'geoms_xform'],
        ['/ur10/upper_arm_link/cylinder_0', 'geoms_xform'],
        ['/ur10/upper_arm_link/cylinder_1', 'geoms_xform'],
        ['/ur10/upper_arm_link/ur10_upper_arm', 'geoms_xform'],
        # forearm_link
        ['/ur10/forearm_link/cylinder', 'geoms_xform'],
        ['/ur10/forearm_link/cylinder_0', 'geoms_xform'],
        ['/ur10/forearm_link/cylinder_1', 'geoms_xform'],
        ['/ur10/forearm_link/ur10_forearm', 'geoms_xform'],
        # wrist_1_link
        ['/ur10/wrist_1_link/cylinder', 'geoms_xform'],
        ['/ur10/wrist_1_link/cylinder_0', 'geoms_xform'],
        ['/ur10/wrist_1_link/ur10_wrist_1', 'geoms_xform'],
        # wrist_2_link
        ['/ur10/wrist_2_link/cylinder', 'geoms_xform'],
        ['/ur10/wrist_2_link/cylinder_0', 'geoms_xform'],
        ['/ur10/wrist_2_link/ur10_wrist_2', 'geoms_xform'],
        # wrist_3_link
        ['/ur10/wrist_3_link/cylinder', 'geoms_xform'],
        ['/ur10/wrist_3_link/ur10_wrist_3', 'geoms_xform'],
    ] # [prim_path, parent_xform_name]
    for task in reparent_tasks:
        prim_path, parent_xform_name = task
        old_parent_path = '/'.join(prim_path.split('/')[:-1])
        new_parent_path = f'{old_parent_path}/{parent_xform_name}'
        UsdGeom.Xform.Define(stage, new_parent_path)
        edits.Add(Sdf.NamespaceEdit.Reparent(prim_path, new_parent_path, -1))
    stage.GetRootLayer().Apply(edits)
    # Save to file
    omni.usd.get_context().save_stage()
    omni.usd.get_context().close_stage()

def create_ur10_instanceable(ur10_mesh_usd_path, ur10_instanceable_usd_path):
    print(f"Creating ur10_instanceable.usd at {ur10_instanceable_usd_path} from {ur10_mesh_usd_path}...")
    omni.client.copy(ur10_mesh_usd_path, ur10_instanceable_usd_path)
    omni.usd.get_context().open_stage(ur10_instanceable_usd_path)
    stage = omni.usd.get_context().get_stage()
    # Set up references and instanceables
    for prim in stage.Traverse():
        if prim.GetTypeName() != 'Xform':
            continue
        # Add reference to visuals_xform, collisions_xform, geoms_xform, and make them instanceable
        path = str(prim.GetPath())
        if path.endswith('visuals_xform') or path.endswith('collisions_xform') or path.endswith('geoms_xform'):
            ref = prim.GetReferences()
            ref.ClearReferences()
            ref.AddReference('./ur10_mesh.usd', path)
            prim.SetInstanceable(True)
    # Save to file
    omni.usd.get_context().save_stage()
    omni.usd.get_context().close_stage()

def create_block_indicator(asset_root):
    asset_usd_path = f'{asset_root}/Isaac/Props/Blocks/block.usd'
    block_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/Blocks/block.usd'
    print(f"Copying block.usd from {asset_usd_path} to {block_usd_path}...")
    omni.client.copy(asset_usd_path, block_usd_path)
    omni.usd.get_context().open_stage(block_usd_path)
    stage = omni.usd.get_context().get_stage()
    edits = Sdf.BatchNamespaceEdit()
    edits.Add(Sdf.NamespaceEdit.Remove('/object/object/collisions'))
    stage.GetRootLayer().Apply(edits)
    omni.usd.get_context().save_stage()
    omni.usd.get_context().close_stage()

    asset_usd_path = f'{asset_root}/Isaac/Props/Blocks/block_instanceable.usd'
    block_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/Blocks/block_instanceable.usd'
    print(f"Copying block_instanceable.usd from {asset_usd_path} to {block_usd_path}...")
    omni.client.copy(asset_usd_path, block_usd_path)
    omni.usd.get_context().open_stage(block_usd_path)
    stage = omni.usd.get_context().get_stage()
    edits = Sdf.BatchNamespaceEdit()
    edits.Add(Sdf.NamespaceEdit.Remove('/object/object/collisions'))
    stage.GetRootLayer().Apply(edits)
    omni.usd.get_context().save_stage()
    omni.usd.get_context().close_stage()

if __name__ == '__main__':
    # Ensure destination directories exist
    os.makedirs('/root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10', exist_ok=True)
    os.makedirs('/root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/Blocks', exist_ok=True)

    assets_root_path = get_assets_root_path()
    if assets_root_path is None:
        print("Error: Could not find Isaac Sim assets folder")
        simulation_app.close()
        exit(1)

    print(f"Found assets root path: {assets_root_path}")
    
    asset_dir_usd_path = f'{assets_root_path}/Isaac/Robots/UR10'
    ur10_dir_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10'
    ur10_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10/ur10.usd'
    ur10_mesh_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10/ur10_mesh.usd'
    ur10_instanceable_usd_path = 'file:///root/OmniIsaacGymEnvs-UR10Reacher/omniisaacgymenvs/usd/UR10/ur10_instanceable.usd'

    create_ur10(asset_dir_usd_path, ur10_dir_usd_path)
    create_ur10_mesh(ur10_usd_path, ur10_mesh_usd_path)
    create_ur10_instanceable(ur10_mesh_usd_path, ur10_instanceable_usd_path)
    create_block_indicator(assets_root_path)

    print("Standalone Asset Generation completed successfully!")
    simulation_app.close()
