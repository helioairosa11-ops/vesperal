"""Monta as cenas de ambiente (ambient/*.tscn) com nós do Godot: ColorRect com shader e GPUParticles2D.
Depois de geradas, abrem-se e afinam-se no editor do Godot como qualquer cena.
Uso: python3 tools/make_ambient.py   (corre a partir da pasta godot/)"""
import os


def C(r, g, b, a=1.0):
    return f"Color({r}, {g}, {b}, {a})"


class Scene:
    def __init__(self):
        self.ext = []
        self.sub = []
        self.nodes = []
        self.n = 0

    def ext_res(self, typ, path):
        for i, (t, p) in enumerate(self.ext):
            if p == path:
                return f'ExtResource("{i + 1}")'
        self.ext.append((typ, path))
        return f'ExtResource("{len(self.ext)}")'

    def sub_res(self, typ, props):
        self.n += 1
        rid = f"{typ}_{self.n}"
        self.sub.append((typ, rid, props))
        return f'SubResource("{rid}")'

    def node(self, name, typ, parent=None, props=None):
        self.nodes.append((name, typ, parent, props or {}))

    def save(self, path):
        out = [f"[gd_scene load_steps={len(self.ext) + len(self.sub) + 1} format=3]", ""]
        for i, (t, p) in enumerate(self.ext):
            out.append(f'[ext_resource type="{t}" path="{p}" id="{i + 1}"]')
        out.append("")
        for typ, rid, props in self.sub:
            out.append(f'[sub_resource type="{typ}" id="{rid}"]')
            for k, v in props.items():
                out.append(f"{k} = {v}")
            out.append("")
        for name, typ, parent, props in self.nodes:
            head = f'[node name="{name}" type="{typ}"' + (f' parent="{parent}"' if parent is not None else "") + "]"
            out.append(head)
            for k, v in props.items():
                out.append(f"{k} = {v}")
            out.append("")
        open(path, "w").write("\n".join(out))


def soft_tex(sc, w=32, h=32):
    g = sc.sub_res("Gradient", {"offsets": "PackedFloat32Array(0, 0.45, 1)",
                                "colors": "PackedColorArray(1, 1, 1, 1, 1, 1, 1, 0.45, 1, 1, 1, 0)"})
    return sc.sub_res("GradientTexture2D", {"gradient": g, "width": w, "height": h, "fill": 1,
                                            "fill_from": "Vector2(0.5, 0.5)", "fill_to": "Vector2(1, 0.5)"})


def streak_tex(sc, w, h, vertical):
    """risco: some nas pontas (gotas na vertical, vento na horizontal)"""
    g = sc.sub_res("Gradient", {"offsets": "PackedFloat32Array(0, 0.5, 1)",
                                "colors": "PackedColorArray(1, 1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 0)"})
    to = "Vector2(0.5, 1)" if vertical else "Vector2(1, 0.5)"
    fr = "Vector2(0.5, 0)" if vertical else "Vector2(0, 0.5)"
    return sc.sub_res("GradientTexture2D", {"gradient": g, "width": w, "height": h, "fill_from": fr, "fill_to": to})


def fade_ramp(sc, c):
    """aparece, vive, desaparece"""
    r, g_, b, a = c
    g = sc.sub_res("Gradient", {"offsets": "PackedFloat32Array(0, 0.2, 0.8, 1)",
                                "colors": f"PackedColorArray({r}, {g_}, {b}, 0, {r}, {g_}, {b}, {a}, {r}, {g_}, {b}, {a}, {r}, {g_}, {b}, 0)"})
    return sc.sub_res("GradientTexture1D", {"gradient": g})


def shader_rect(sc, name, parent, shader, par, params):
    mprops = {"shader": sc.ext_res("Shader", f"res://ambient/{shader}.gdshader")}
    for k, v in params.items():
        mprops[f"shader_parameter/{k}"] = v
    m = sc.sub_res("ShaderMaterial", mprops)
    sc.node(name, "ColorRect", parent, {"material": m, "mouse_filter": 2, "metadata/par": par})


def particles(sc, name, parent, span, amount, lifetime, tex, color, pm, z=0, add=False):
    props = {"emission_shape": 3, "emission_box_extents": f"Vector3(400, {pm.pop('h', 10)}, 1)",
             "color_ramp": fade_ramp(sc, color)}
    props.update(pm)
    mat = sc.sub_res("ParticleProcessMaterial", props)
    nprops = {"amount": amount, "lifetime": lifetime, "preprocess": lifetime, "local_coords": "false",
              "process_material": mat, "texture": tex, "metadata/span": span}
    if add:
        nprops["material"] = sc.sub_res("CanvasItemMaterial", {"blend_mode": 1})
    if z:
        nprops["z_index"] = z
    sc.node(name, "GPUParticles2D", parent, nprops)


def base(sc):
    sc.node("Ambient", "Node2D", None, {"script": sc.ext_res("Script", "res://ambient/ambient.gd")})
    sc.node("Back", "Node2D", ".")
    sc.node("Front", "Node2D", ".", {"z_index": 145})


# ------------------------------------------------------------------ Coveiro: debaixo da terra
def coveiro():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    drip = streak_tex(sc, 2, 14, True)
    # atrás da sala: névoa verde-acinzentada em duas profundidades e feixes de luz a cair das fendas do tecto
    shader_rect(sc, "RaysFromCracks", "Back", "godrays", 0.15,
                {"tint": C(0.75, 0.9, 0.8, 0.22), "angle": 0.18, "count": 3.5, "sharp": 0.58, "length_y": 0.95})
    shader_rect(sc, "FogFar", "Back", "fog", 0.08,
                {"tint": C(0.45, 0.58, 0.52, 0.55), "scale": 2.0, "speed": "Vector2(0.015, 0.004)", "band_top": 0.45, "band_bottom": 1.3, "edge": 0.35})
    shader_rect(sc, "CeilingDark", "Back", "fog", 0.1,
                {"tint": C(0.02, 0.02, 0.03, 0.95), "scale": 3.0, "speed": "Vector2(0.004, 0)", "band_top": -0.6, "band_bottom": 0.16, "edge": 0.14, "contrast": 0.6})
    # pó a pairar na luz
    particles(sc, "DustMotes", "Back", 0.5, 70, 9.0, dot, (0.8, 0.9, 0.8, 0.55),
              {"h": 200, "direction": "Vector3(0.3, -1, 0)", "spread": 180.0, "initial_velocity_min": 2.0, "initial_velocity_max": 7.0,
               "gravity": "Vector3(0, 0, 0)", "scale_min": 0.05, "scale_max": 0.14, "turbulence_enabled": "true",
               "turbulence_noise_strength": 2.0, "turbulence_noise_scale": 3.0, "turbulence_influence_min": 0.05, "turbulence_influence_max": 0.15}, add=True)
    # à frente: terra a desprender-se do tecto, gotas de água e névoa rasteira
    particles(sc, "FallingDirt", "Front", 0.0, 40, 3.5, dot, (0.45, 0.4, 0.35, 0.8),
              {"h": 4, "direction": "Vector3(0, 1, 0)", "spread": 8.0, "initial_velocity_min": 5.0, "initial_velocity_max": 20.0,
               "gravity": "Vector3(4, 70, 0)", "scale_min": 0.03, "scale_max": 0.07})
    particles(sc, "WaterDrips", "Front", 0.0, 14, 1.6, drip, (0.65, 0.8, 0.9, 0.55),
              {"h": 4, "direction": "Vector3(0, 1, 0)", "spread": 0.0, "initial_velocity_min": 30.0, "initial_velocity_max": 60.0,
               "gravity": "Vector3(0, 380, 0)", "scale_min": 0.8, "scale_max": 1.3})
    shader_rect(sc, "FogGround", "Front", "fog", 0.35,
                {"tint": C(0.55, 0.65, 0.6, 0.35), "scale": 2.6, "speed": "Vector2(0.03, 0)", "band_top": 0.9, "band_bottom": 1.5, "edge": 0.18})
    sc.save("ambient/ambient_coveiro.tscn")


# ------------------------------------------------------------------ arena do Coveiro: a cova dele, luz âmbar a entrar pelo buraco que cavou
def coveiro_arena():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    drip = streak_tex(sc, 2, 14, True)
    shader_rect(sc, "ShaftFromHole", "Back", "godrays", 0.05,
                {"tint": C(1.0, 0.78, 0.45, 0.42), "angle": 0.08, "count": 1.2, "sharp": 0.62, "length_y": 1.2})
    shader_rect(sc, "FogAmber", "Back", "fog", 0.08,
                {"tint": C(0.75, 0.55, 0.32, 0.5), "scale": 1.8, "speed": "Vector2(0.012, 0.006)", "band_top": 0.5, "band_bottom": 1.3, "edge": 0.35})
    shader_rect(sc, "CeilingDark", "Back", "fog", 0.1,
                {"tint": C(0.02, 0.015, 0.01, 0.97), "scale": 3.0, "speed": "Vector2(0.003, 0)", "band_top": -0.6, "band_bottom": 0.2, "edge": 0.16, "contrast": 0.6})
    particles(sc, "GoldDust", "Back", 0.5, 90, 9.0, dot, (1.0, 0.8, 0.5, 0.7),
              {"h": 200, "direction": "Vector3(0.2, -1, 0)", "spread": 180.0, "initial_velocity_min": 2.0, "initial_velocity_max": 6.0,
               "gravity": "Vector3(0, 0, 0)", "scale_min": 0.05, "scale_max": 0.15, "turbulence_enabled": "true",
               "turbulence_noise_strength": 2.0, "turbulence_noise_scale": 3.0, "turbulence_influence_min": 0.05, "turbulence_influence_max": 0.15}, add=True)
    # terra a cair em cascata do buraco no tecto, e gotas
    particles(sc, "DirtCascade", "Front", 0.0, 120, 2.2, dot, (0.4, 0.33, 0.25, 0.9),
              {"h": 3, "direction": "Vector3(0, 1, 0)", "spread": 4.0, "initial_velocity_min": 10.0, "initial_velocity_max": 30.0,
               "gravity": "Vector3(0, 160, 0)", "scale_min": 0.03, "scale_max": 0.08})
    particles(sc, "WaterDrips", "Front", 0.0, 10, 1.6, drip, (0.85, 0.75, 0.6, 0.5),
              {"h": 4, "direction": "Vector3(0, 1, 0)", "spread": 0.0, "initial_velocity_min": 30.0, "initial_velocity_max": 60.0,
               "gravity": "Vector3(0, 380, 0)", "scale_min": 0.8, "scale_max": 1.3})
    shader_rect(sc, "FogGround", "Front", "fog", 0.35,
                {"tint": C(0.7, 0.55, 0.38, 0.38), "scale": 2.4, "speed": "Vector2(0.02, 0)", "band_top": 0.88, "band_bottom": 1.5, "edge": 0.18})
    sc.save("ambient/ambient_coveiro_arena.tscn")


# ------------------------------------------------------------------ Sineiro: campanário aberto, acima das nuvens
def sineiro():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    wind = streak_tex(sc, 64, 2, False)
    leaf = soft_tex(sc, 10, 5)
    shader_rect(sc, "CloudsHigh", "Back", "clouds", 0.05,
                {"col_dark": C(0.2, 0.18, 0.28, 0.45), "col_light": C(0.7, 0.62, 0.8, 0.5), "cover": 0.55, "scale": 1.8,
                 "speed": "Vector2(0.09, 0)", "band_top": -0.3, "band_bottom": 0.3, "edge": 0.2})
    shader_rect(sc, "CloudSeaFar", "Back", "clouds", 0.1,
                {"col_dark": C(0.32, 0.3, 0.42, 0.95), "col_light": C(0.78, 0.72, 0.86, 0.95), "cover": 0.38, "scale": 2.4,
                 "speed": "Vector2(0.12, 0)", "band_top": 0.62, "band_bottom": 1.5, "edge": 0.1})
    shader_rect(sc, "CloudSeaNear", "Back", "clouds", 0.2,
                {"col_dark": C(0.4, 0.38, 0.5, 1.0), "col_light": C(0.88, 0.84, 0.95, 1.0), "cover": 0.42, "scale": 1.6,
                 "speed": "Vector2(0.2, 0)", "band_top": 0.8, "band_bottom": 1.6, "edge": 0.08})
    shader_rect(sc, "WindFar", "Back", "wind", 0.12,
                {"tint": C(0.85, 0.85, 1.0, 0.3), "lanes": 7.0, "speed": 0.7, "curl": 0.1, "width": 0.025, "gust_len": 0.45})
    # à frente: correntes de vento mais fortes, folhas e palha a voar, névoa a passar rente
    shader_rect(sc, "WindNear", "Front", "wind", 0.3,
                {"tint": C(0.95, 0.95, 1.0, 0.4), "lanes": 5.0, "speed": 1.4, "curl": 0.16, "width": 0.02, "gust_len": 0.3, "band_top": 0.15, "band_bottom": 0.9})
    particles(sc, "Leaves", "Front", 0.4, 22, 4.0, leaf, (0.55, 0.45, 0.35, 0.9),
              {"h": 160, "direction": "Vector3(-1, 0.1, 0)", "spread": 20.0, "initial_velocity_min": 120.0, "initial_velocity_max": 260.0,
               "gravity": "Vector3(-30, 25, 0)", "scale_min": 0.5, "scale_max": 1.0, "angle_min": -180.0, "angle_max": 180.0,
               "angular_velocity_min": -400.0, "angular_velocity_max": 400.0, "turbulence_enabled": "true",
               "turbulence_noise_strength": 6.0, "turbulence_noise_scale": 2.0, "turbulence_influence_min": 0.1, "turbulence_influence_max": 0.3})
    shader_rect(sc, "MistNear", "Front", "fog", 0.4,
                {"tint": C(0.8, 0.78, 0.9, 0.22), "scale": 2.0, "speed": "Vector2(0.25, 0)", "band_top": 0.85, "band_bottom": 1.5, "edge": 0.2})
    sc.save("ambient/ambient_sineiro.tscn")


if __name__ == "__main__":
    os.makedirs("ambient", exist_ok=True)
    coveiro()
    coveiro_arena()
    sineiro()
    print("ok")
