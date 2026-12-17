"""Monta as cenas dos efeitos de ataque (vfx/*.tscn): rasto do golpe, impacto e golpe no chão.
Abrem-se e afinam-se no editor do Godot. Uso: python3 tools/make_vfx.py (a partir de godot/)"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from make_ambient import Scene, soft_tex, streak_tex, fade_ramp, C


def root(sc):
    sc.node("Vfx", "Node2D", None, {"script": sc.ext_res("Script", "res://vfx/vfx.gd"), "z_index": 60})


def shader_mat(sc, shader, params, local=True):
    props = {"resource_local_to_scene": "true", "shader": sc.ext_res("Shader", f"res://vfx/{shader}.gdshader")}
    for k, v in params.items():
        props[f"shader_parameter/{k}"] = v
    return sc.sub_res("ShaderMaterial", props)


def burst(sc, name, amount, life, tex, color, pm, add=True, meta=None):
    props = {"emission_shape": 1, "emission_sphere_radius": pm.pop("r", 2.0), "color_ramp": fade_ramp(sc, color)}
    props.update(pm)
    mat = sc.sub_res("ParticleProcessMaterial", props)
    n = {"emitting": "false", "amount": amount, "lifetime": life, "one_shot": "true", "explosiveness": 0.95,
         "local_coords": "false", "process_material": mat, "texture": tex, "visibility_rect": "Rect2(-200, -200, 400, 400)"}
    if add:
        n["material"] = sc.sub_res("CanvasItemMaterial", {"blend_mode": 1})
    for k, v in (meta or {}).items():
        n[f"metadata/{k}"] = v
    sc.node(name, "GPUParticles2D", ".", n)


def slash():
    sc = Scene(); root(sc)
    sc.node("Arc", "ColorRect", ".", {"material": shader_mat(sc, "slash", {"progress": 0.0}), "mouse_filter": 2})
    spark = streak_tex(sc, 2, 14, True)
    burst(sc, "Sparks", 8, 0.35, spark, (1.0, 0.85, 0.55, 1.0),
          {"direction": "Vector3(1, -0.3, 0)", "spread": 35.0, "initial_velocity_min": 140.0, "initial_velocity_max": 260.0,
           "gravity": "Vector3(0, 500, 0)", "damping_min": 60.0, "damping_max": 120.0, "particle_flag_align_y": "true", "scale_min": 0.8, "scale_max": 1.4},
          meta={"aim": -0.3, "tint": "true"})
    sc.save("vfx/slash_vfx.tscn")


def impact():
    sc = Scene(); root(sc)
    sc.node("Shock", "ColorRect", ".", {"material": shader_mat(sc, "shockwave", {"radius": 0.0, "strength": 0.02}), "mouse_filter": 2})
    glow = soft_tex(sc, 48, 48)
    sc.node("Flash", "Sprite2D", ".", {"texture": glow, "material": sc.sub_res("CanvasItemMaterial", {"blend_mode": 1})})
    spark = streak_tex(sc, 2, 16, True)
    burst(sc, "Sparks", 14, 0.32, spark, (1.0, 0.9, 0.65, 1.0),
          {"direction": "Vector3(1, 0, 0)", "spread": 70.0, "initial_velocity_min": 160.0, "initial_velocity_max": 340.0,
           "gravity": "Vector3(0, 420, 0)", "damping_min": 80.0, "damping_max": 160.0, "particle_flag_align_y": "true", "scale_min": 0.7, "scale_max": 1.5},
          meta={"aim": -0.25, "tint": "true"})
    dot = soft_tex(sc, 8, 8)
    burst(sc, "Embers", 10, 0.55, dot, (1.0, 0.75, 0.4, 0.9),
          {"direction": "Vector3(1, -1, 0)", "spread": 90.0, "initial_velocity_min": 30.0, "initial_velocity_max": 90.0,
           "gravity": "Vector3(0, -20, 0)", "scale_min": 0.3, "scale_max": 0.7}, meta={"aim": -1.0, "tint": "true"})
    sc.save("vfx/impact_vfx.tscn")


def slam():
    sc = Scene(); root(sc)
    sc.node("Shock", "ColorRect", ".", {"material": shader_mat(sc, "shockwave", {"radius": 0.0, "strength": 0.03, "thickness": 0.1}),
                                         "mouse_filter": 2, "scale": "Vector2(1, 0.35)"})
    glow = soft_tex(sc, 48, 48)
    sc.node("Flash", "Sprite2D", ".", {"texture": glow, "material": sc.sub_res("CanvasItemMaterial", {"blend_mode": 1}), "scale": "Vector2(1, 0.5)"})
    dust = soft_tex(sc, 24, 24)
    for s, nm in [(1, "DustR"), (-1, "DustL")]:
        burst(sc, nm, 10, 0.7, dust, (0.62, 0.56, 0.5, 0.75),
              {"r": 6.0, "direction": f"Vector3({s}, -0.25, 0)", "spread": 14.0, "initial_velocity_min": 70.0, "initial_velocity_max": 190.0,
               "gravity": "Vector3(0, -15, 0)", "damping_min": 160.0, "damping_max": 240.0, "scale_min": 0.6, "scale_max": 1.3}, add=False)
    rock = sc.sub_res("GradientTexture2D", {"gradient": sc.sub_res("Gradient", {"offsets": "PackedFloat32Array(0, 1)",
                      "colors": "PackedColorArray(0.55, 0.5, 0.45, 1, 0.3, 0.27, 0.25, 1)"}), "width": 3, "height": 3})
    burst(sc, "Rocks", 12, 0.8, rock, (1.0, 1.0, 1.0, 1.0),
          {"direction": "Vector3(0, -1, 0)", "spread": 55.0, "initial_velocity_min": 150.0, "initial_velocity_max": 300.0,
           "gravity": "Vector3(0, 900, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -500.0, "angular_velocity_max": 500.0,
           "scale_min": 0.7, "scale_max": 1.6}, add=False)
    sc.save("vfx/slam_vfx.tscn")


if __name__ == "__main__":
    slash(); impact(); slam(); print("ok")
