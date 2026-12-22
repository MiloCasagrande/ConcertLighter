#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Milo Casagrande
# SPDX-License-Identifier: MPL-2.0
"""
Headless Blender 5.3+ Cycles script to generate a photorealistic classic
ivory paraffin wax candle asset (`assets/images/lighter_candle.png`).

Run via:
  /opt/homebrew/bin/blender --background --python scripts/generate_candle_asset.py
"""

import math
import os
import bpy
import bmesh
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view


def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_wax_material(name: str, is_melted_pool: bool = False) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new(type='ShaderNodeOutputMaterial')
    output.location = (650, 0)

    bsdf = nodes.new(type='ShaderNodeBsdfPrincipled')
    bsdf.location = (280, 0)

    if is_melted_pool:
        # Glossy liquid/translucent melted pool inside the crater
        bsdf.inputs['Base Color'].default_value = (0.76, 0.65, 0.48, 1.0)
        bsdf.inputs['Subsurface Weight'].default_value = 0.92
        bsdf.inputs['Subsurface Radius'].default_value = (1.0, 0.45, 0.16)
        bsdf.inputs['Subsurface Scale'].default_value = 0.09
        bsdf.inputs['Roughness'].default_value = 0.06
        bsdf.inputs['Specular IOR Level'].default_value = 0.58
        bsdf.inputs['Coat Weight'].default_value = 0.75
        bsdf.inputs['Coat Roughness'].default_value = 0.04
        bsdf.inputs['IOR'].default_value = 1.44
    else:
        # Classic warm ivory paraffin wax with realistic subsurface translucency
        bsdf.inputs['Base Color'].default_value = (0.83, 0.76, 0.63, 1.0)
        bsdf.inputs['Subsurface Weight'].default_value = 0.82
        bsdf.inputs['Subsurface Radius'].default_value = (1.0, 0.46, 0.18)
        bsdf.inputs['Subsurface Scale'].default_value = 0.055
        bsdf.inputs['Specular IOR Level'].default_value = 0.42
        bsdf.inputs['Coat Weight'].default_value = 0.12
        bsdf.inputs['Coat Roughness'].default_value = 0.28
        bsdf.inputs['IOR'].default_value = 1.44

        tex_coord = nodes.new(type='ShaderNodeTexCoord')
        tex_coord.location = (-720, 0)

        # Subtle vertical hand-dipped & melt-sheen variation
        noise = nodes.new(type='ShaderNodeTexNoise')
        noise.location = (-460, 140)
        noise.inputs['Scale'].default_value = 10.0
        noise.inputs['Detail'].default_value = 6.0
        noise.inputs['Roughness'].default_value = 0.55
        links.new(tex_coord.outputs['Object'], noise.inputs['Vector'])

        rough_ramp = nodes.new(type='ShaderNodeMapRange')
        rough_ramp.location = (-160, 160)
        rough_ramp.inputs['From Min'].default_value = 0.25
        rough_ramp.inputs['From Max'].default_value = 0.75
        rough_ramp.inputs['To Min'].default_value = 0.28
        rough_ramp.inputs['To Max'].default_value = 0.46
        links.new(noise.outputs['Fac'], rough_ramp.inputs['Value'])
        links.new(rough_ramp.outputs['Result'], bsdf.inputs['Roughness'])

        # Fine paraffin micro-grain bump
        noise_bump = nodes.new(type='ShaderNodeTexNoise')
        noise_bump.location = (-460, -140)
        noise_bump.inputs['Scale'].default_value = 26.0
        noise_bump.inputs['Detail'].default_value = 5.0
        links.new(tex_coord.outputs['Object'], noise_bump.inputs['Vector'])

        bump = nodes.new(type='ShaderNodeBump')
        bump.location = (-80, -140)
        bump.inputs['Strength'].default_value = 0.04
        bump.inputs['Distance'].default_value = 0.004
        links.new(noise_bump.outputs['Fac'], bump.inputs['Height'])
        links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])

    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
    return mat


def create_wick_material() -> bpy.types.Material:
    mat = bpy.data.materials.new(name='CandleWick')
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    output = nodes.new(type='ShaderNodeOutputMaterial')
    output.location = (650, 0)

    bsdf = nodes.new(type='ShaderNodeBsdfPrincipled')
    bsdf.location = (320, 0)
    bsdf.inputs['Roughness'].default_value = 0.94
    bsdf.inputs['Specular IOR Level'].default_value = 0.10

    tex_coord = nodes.new(type='ShaderNodeTexCoord')
    tex_coord.location = (-580, 0)

    sep_xyz = nodes.new(type='ShaderNodeSeparateXYZ')
    sep_xyz.location = (-360, 140)
    links.new(tex_coord.outputs['Generated'], sep_xyz.inputs['Vector'])

    # Soaked cotton at base -> dark brown -> deep charred black tip
    ramp = nodes.new(type='ShaderNodeValToRGB')
    ramp.location = (-100, 140)
    elems = ramp.color_ramp.elements
    elems[0].position = 0.0
    elems[0].color = (0.58, 0.48, 0.34, 1.0)
    elems[1].position = 0.48
    elems[1].color = (0.025, 0.02, 0.018, 1.0)
    mid = ramp.color_ramp.elements.new(0.24)
    mid.color = (0.20, 0.14, 0.09, 1.0)
    links.new(sep_xyz.outputs['Z'], ramp.inputs['Fac'])
    links.new(ramp.outputs['Color'], bsdf.inputs['Base Color'])

    # Braided cotton fiber diagonal bump
    wave = nodes.new(type='ShaderNodeTexWave')
    wave.location = (-360, -120)
    wave.wave_type = 'BANDS'
    wave.bands_direction = 'DIAGONAL'
    wave.inputs['Scale'].default_value = 22.0
    wave.inputs['Distortion'].default_value = 3.0
    links.new(tex_coord.outputs['Object'], wave.inputs['Vector'])

    bump = nodes.new(type='ShaderNodeBump')
    bump.location = (40, -120)
    bump.inputs['Strength'].default_value = 0.42
    bump.inputs['Distance'].default_value = 0.004
    links.new(wave.outputs['Fac'], bump.inputs['Height'])
    links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])

    links.new(bsdf.outputs['BSDF'], output.inputs['Surface'])
    return mat


def rim_height_offset(theta: float) -> float:
    """Organic asymmetric melted rim undulation around the candle top."""
    # Front of candle faces -Y (theta = -pi/2); dip slightly at front to reveal pool.
    return (
        0.018 * math.sin(theta + 1.05)
        + 0.009 * math.cos(2.0 * theta - 0.5)
        + 0.005 * math.sin(3.0 * theta + 0.8)
        - 0.022 * math.exp(-((theta + math.pi * 0.5 - 0.18) ** 2) / 0.30)
    )


def sculpted_wax_drip_bulge(theta: float, z: float, height: float) -> float:
    """
    Seamless organic solidified wax rivulets sculpted directly into the upper
    candle mesh so there are zero mesh-intersection shadow artifacts.
    """
    # (center_theta, width_rad, top_z_frac, length, max_bulge)
    rivulets = [
        (-math.pi * 0.5 - 0.48, 0.085, 0.992, 0.24, 0.013),
        (-math.pi * 0.5 + 0.36, 0.095, 0.994, 0.33, 0.016),
        (-math.pi * 0.5 - 0.92, 0.075, 0.990, 0.14, 0.010),
    ]
    bulge = 0.0
    for c_theta, width_rad, top_frac, length, max_bulge in rivulets:
        # Angular distance wrapped to [-pi, pi]
        d_ang = math.atan2(math.sin(theta - c_theta), math.cos(theta - c_theta))
        # Slight organic curve in angle as drip goes down
        z_top = height * top_frac + rim_height_offset(c_theta)
        v = (z_top - z) / length  # 0 at rim, 1 at teardrop bottom
        if 0.0 <= v <= 1.0:
            wiggle_ang = d_ang - 0.032 * math.sin(v * math.pi * 1.4)
            # Narrower stem at top, slightly wider bulbous teardrop near v=0.82
            local_width = width_rad * (0.68 + 0.48 * (v ** 1.4))
            ang_profile = math.exp(-((wiggle_ang / local_width) ** 2))
            # Vertical teardrop envelope (smooth start at rim, bulbous bottom, smooth end)
            vert_profile = math.sin(math.pi * (v ** 0.7)) * (0.55 + 0.65 * (v ** 1.6))
            bulge += max_bulge * ang_profile * vert_profile
    return bulge


def build_candle_body(radius: float, height: float) -> bpy.types.Object:
    """Builds a smooth, organically dipped paraffin pillar with concave melted pool."""
    bm = bmesh.new()

    n_seg = 128
    outer_rings = 72
    rim_rings = 10
    pool_rings = 16

    rings = []

    # 1. Outer shaft from bottom (z=0) to rim crest
    for i in range(outer_rings):
        t = i / (outer_rings - 1)
        if t < 0.03:
            bt = t / 0.03
            r_base = radius * (0.93 + 0.07 * math.sin(bt * math.pi * 0.5))
            z_base = height * t
        else:
            r_base = radius * (1.0 - 0.015 * t)
            z_base = height * t

        ring_verts = []
        for j in range(n_seg):
            theta = (2.0 * math.pi * j) / n_seg
            wobble = (
                0.0024 * math.sin(theta * 2.0 + t * 4.5)
                + 0.0014 * math.cos(theta * 3.0 - t * 6.0)
            ) * math.sin(t * math.pi)
            z = z_base
            if t > 0.72:
                rim_blend = ((t - 0.72) / 0.28) ** 2
                z += rim_height_offset(theta) * rim_blend

            drip_bulge = sculpted_wax_drip_bulge(theta, z, height)
            r = r_base + wobble + drip_bulge

            v = bm.verts.new((r * math.cos(theta), r * math.sin(theta), z))
            ring_verts.append(v)
        rings.append(('outer', ring_verts))

    # 2. Rounded melted rim lip curving inward to the pool wall
    outer_top_r = radius * (1.0 - 0.015)
    inner_pool_r = radius * 0.74
    rim_thickness_z = 0.020

    for i in range(1, rim_rings + 1):
        u = i / rim_rings
        angle = u * math.pi * 0.85
        r_curr = inner_pool_r + (outer_top_r - inner_pool_r) * (0.5 + 0.5 * math.cos(u * math.pi))
        z_arch = math.sin(angle) * rim_thickness_z - (u ** 2) * 0.060

        ring_verts = []
        for j in range(n_seg):
            theta = (2.0 * math.pi * j) / n_seg
            z_rim = height + rim_height_offset(theta) * (1.0 - 0.45 * u) + z_arch
            v = bm.verts.new((r_curr * math.cos(theta), r_curr * math.sin(theta), z_rim))
            ring_verts.append(v)
        rings.append(('rim', ring_verts))

    # 3. Concave melted wax pool descending toward center wick
    pool_center_z = height - 0.120
    for i in range(1, pool_rings):
        u = i / pool_rings
        r_curr = inner_pool_r * (1.0 - u * 0.94)
        meniscus = 0.008 * math.exp(-((1.0 - u) * 5.0) ** 2)
        bowl = 1.0 - (1.0 - u) ** 2
        z_dish = (height - 0.060) + (pool_center_z - (height - 0.060)) * bowl + meniscus

        ring_verts = []
        for j in range(n_seg):
            theta = (2.0 * math.pi * j) / n_seg
            z_final = z_dish + rim_height_offset(theta) * 0.5 * ((1.0 - u) ** 2)
            v = bm.verts.new((r_curr * math.cos(theta), r_curr * math.sin(theta), z_final))
            ring_verts.append(v)
        rings.append(('pool', ring_verts))

    # Connect rings into quad faces; mark pool faces directly on BMFace
    for k in range(len(rings) - 1):
        kind_a, ra = rings[k]
        kind_b, rb = rings[k + 1]
        is_pool = (kind_a == 'pool' or kind_b == 'pool')
        for j in range(n_seg):
            j_next = (j + 1) % n_seg
            f = bm.faces.new((ra[j], ra[j_next], rb[j_next], rb[j]))
            f.smooth = True
            if is_pool:
                f.material_index = 1

    # Cap bottom center
    bottom_center = bm.verts.new((0.0, 0.0, 0.0))
    bottom_ring = rings[0][1]
    for j in range(n_seg):
        j_next = (j + 1) % n_seg
        f = bm.faces.new((bottom_ring[j_next], bottom_ring[j], bottom_center))
        f.smooth = True

    # Cap top pool center
    pool_center = bm.verts.new((0.0, 0.0, pool_center_z + 0.007))
    top_inner_ring = rings[-1][1]
    for j in range(n_seg):
        j_next = (j + 1) % n_seg
        f = bm.faces.new((top_inner_ring[j], top_inner_ring[j_next], pool_center))
        f.smooth = True
        f.material_index = 1

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new('CandleBodyMesh')
    bm.to_mesh(mesh)
    bm.free()

    obj = bpy.data.objects.new('CandleBody', mesh)
    bpy.context.collection.objects.link(obj)

    wax_mat = create_wax_material('CandleWaxOuter', is_melted_pool=False)
    pool_mat = create_wax_material('CandleWaxPool', is_melted_pool=True)
    obj.data.materials.append(wax_mat)
    obj.data.materials.append(pool_mat)

    subsurf = obj.modifiers.new(name='Subsurf', type='SUBSURF')
    subsurf.levels = 2
    subsurf.render_levels = 2

    return obj


def build_wick(pool_z: float, tip_z: float) -> tuple[bpy.types.Object, Vector]:
    """Builds a gently curved braided cotton wick emerging from the melted pool."""
    curve_data = bpy.data.curves.new('CandleWickCurve', type='CURVE')
    curve_data.dimensions = '3D'
    curve_data.resolution_u = 24
    curve_data.bevel_depth = 0.0095
    curve_data.bevel_resolution = 8
    curve_data.use_fill_caps = True

    spline = curve_data.splines.new('BEZIER')
    pts = [
        Vector((0.0, 0.0, pool_z - 0.015)),
        Vector((0.002, -0.002, pool_z + (tip_z - pool_z) * 0.45)),
        Vector((0.014, -0.005, tip_z)),
    ]
    spline.bezier_points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        bp = spline.bezier_points[i]
        bp.co = p
        bp.handle_left_type = 'AUTO'
        bp.handle_right_type = 'AUTO'

    wick_obj = bpy.data.objects.new('CandleWick', curve_data)
    bpy.context.collection.objects.link(wick_obj)
    wick_obj.data.materials.append(create_wick_material())
    return wick_obj, pts[-1]


def setup_lighting_and_camera(candle_height: float):
    cam_data = bpy.data.cameras.new('MainCamera')
    cam_data.lens = 85.0
    cam_data.sensor_width = 36.0
    cam_obj = bpy.data.objects.new('MainCamera', cam_data)
    bpy.context.collection.objects.link(cam_obj)
    bpy.context.scene.camera = cam_obj

    # Slightly elevated (~10.5 deg) front view so the melted pool & rim lip are visible
    target = Vector((0.0, 0.0, candle_height * 0.545))
    cam_pos = Vector((0.0, -4.55, candle_height * 0.545 + 0.84))
    cam_obj.location = cam_pos
    direction = target - cam_pos
    cam_obj.rotation_euler = direction.to_track_quat('-Z', 'Y').to_euler()

    # Low neutral ambient world for rich dark-stage contrast
    world = bpy.data.worlds.new('StudioWorld')
    bpy.context.scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes.get('Background')
    if bg:
        bg.inputs['Color'].default_value = (0.03, 0.028, 0.025, 1.0)
        bg.inputs['Strength'].default_value = 0.45

    def add_area_light(name, loc, target_pt, energy, size, color):
        ld = bpy.data.lights.new(name=name, type='AREA')
        ld.energy = energy
        ld.size = size
        ld.color = color
        lo = bpy.data.objects.new(name, ld)
        bpy.context.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector(target_pt) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        return lo

    # Warm-neutral studio key light (front-left) for rich cylindrical volume
    add_area_light(
        'KeyLight',
        (-2.1, -2.0, candle_height * 1.05),
        (0.0, 0.0, candle_height * 0.52),
        energy=115.0,
        size=1.8,
        color=(1.0, 0.95, 0.87),
    )

    # Gentle warm-neutral fill light (right side, keeps shadow side creamy not blue)
    add_area_light(
        'FillLight',
        (2.3, -1.3, candle_height * 0.48),
        (0.0, 0.0, candle_height * 0.50),
        energy=32.0,
        size=2.4,
        color=(1.0, 0.94, 0.86),
    )

    # Edge rim light (back-right) for crisp dark-stage separation
    add_area_light(
        'RimLightRight',
        (1.4, 1.9, candle_height * 0.88),
        (0.0, 0.0, candle_height * 0.55),
        energy=85.0,
        size=1.4,
        color=(1.0, 0.94, 0.86),
    )

    # Subtle left rim light
    add_area_light(
        'RimLightLeft',
        (-1.5, 1.8, candle_height * 0.72),
        (0.0, 0.0, candle_height * 0.50),
        energy=50.0,
        size=1.5,
        color=(1.0, 0.96, 0.90),
    )

    # Overhead fill to catch glossy melted pool meniscus & charred wick texture
    add_area_light(
        'TopPoolLight',
        (0.1, -0.45, candle_height + 1.35),
        (0.0, 0.0, candle_height - 0.06),
        energy=36.0,
        size=0.85,
        color=(1.0, 0.92, 0.80),
    )

    return cam_obj


def configure_render(output_path: str):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 96
    scene.cycles.seed = 0
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 8
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 3
    scene.cycles.transmission_bounces = 4

    scene.render.resolution_x = 768
    scene.render.resolution_y = 1376
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = 'PNG'
    scene.render.image_settings.color_mode = 'RGBA'
    scene.render.image_settings.color_depth = '8'
    scene.render.filepath = output_path

    try:
        scene.view_settings.view_transform = 'AgX'
        scene.view_settings.look = 'AgX - Medium High Contrast'
    except Exception:
        scene.view_settings.view_transform = 'Filmic'
        scene.view_settings.look = 'Medium High Contrast'
    scene.view_settings.exposure = 0.0


def main():
    clear_scene()

    candle_radius = 0.255
    candle_height = 1.66
    wick_tip_z = candle_height + 0.075

    build_candle_body(candle_radius, candle_height)
    _, wick_tip_world = build_wick(candle_height - 0.115, wick_tip_z)

    cam_obj = setup_lighting_and_camera(candle_height)

    repo_root = os.path.abspath(os.path.join(os.path.dirname(__file__), '..'))
    output_path = os.path.join(repo_root, 'assets', 'images', 'lighter_candle.png')
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    configure_render(output_path)

    bpy.context.view_layer.update()
    scene = bpy.context.scene

    def to_image_uv(pt: Vector):
        co = world_to_camera_view(scene, cam_obj, pt)
        return (co.x, 1.0 - co.y)

    wick_u, wick_v = to_image_uv(wick_tip_world)
    left_u, _ = to_image_uv(Vector((-candle_radius, 0.0, candle_height * 0.5)))
    right_u, _ = to_image_uv(Vector((candle_radius, 0.0, candle_height * 0.5)))
    _, front_rim_v = to_image_uv(Vector((0.0, -candle_radius, candle_height - 0.01)))
    _, bottom_v = to_image_uv(Vector((0.0, -candle_radius * 0.8, 0.02)))

    print('=== CALIBRATED CANDLE COORDINATES ===')
    print(f'wickAnchorRatio: ({wick_u:.4f}, {wick_v:.4f})')
    print(f'bodyLeft:  {left_u:.4f}')
    print(f'bodyRight: {right_u:.4f}')
    print(f'rimY:      {front_rim_v:.4f}')
    print(f'bottomY:   {bottom_v:.4f}')
    print('====================================')

    bpy.ops.render.render(write_still=True)
    print(f'Rendered candle asset to {output_path}')


if __name__ == '__main__':
    main()
