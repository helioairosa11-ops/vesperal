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


# ------------------------------------------------------------------ arenas: os objetos soltos no ar são partículas animadas
def P(sc, name, parent, span, amount, life, tex, color, pm, add=False, meta=None, pixel=False, z=0):
    particles(sc, name, parent, span, amount, life, tex, color, pm, z=z, add=add)
    nd = sc.nodes[-1][3]
    for k, v in (meta or {}).items():
        nd[f"metadata/{k}"] = v
    if pixel:
        nd["texture_filter"] = 1


def img(sc, n):
    return sc.ext_res("Texture2D", f"res://ambient/tex/{n}.png")


def arena_ozias():
    sc = Scene(); base(sc)
    # partituras a esvoaçar, a rodar e a planar nas correntes de ar do órgão
    P(sc, "SheetMusic", "Back", 0.45, 16, 10.0, img(sc, "page"), (1.0, 1.0, 1.0, 1.0),
      {"h": 190, "direction": "Vector3(1, -0.15, 0)", "spread": 40.0, "initial_velocity_min": 12.0, "initial_velocity_max": 32.0,
       "gravity": "Vector3(3, 5, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -70.0, "angular_velocity_max": 70.0,
       "scale_min": 0.9, "scale_max": 1.5, "turbulence_enabled": "true", "turbulence_noise_strength": 6.0, "turbulence_noise_scale": 2.5,
       "turbulence_influence_min": 0.15, "turbulence_influence_max": 0.35}, pixel=True)
    P(sc, "SheetMusicNear", "Front", 0.5, 5, 7.0, img(sc, "page"), (1.0, 1.0, 1.0, 1.0),
      {"h": 170, "direction": "Vector3(1, -0.1, 0)", "spread": 30.0, "initial_velocity_min": 25.0, "initial_velocity_max": 50.0,
       "gravity": "Vector3(4, 8, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -120.0, "angular_velocity_max": 120.0,
       "scale_min": 1.8, "scale_max": 2.4, "turbulence_enabled": "true", "turbulence_noise_strength": 7.0, "turbulence_noise_scale": 2.0,
       "turbulence_influence_min": 0.2, "turbulence_influence_max": 0.4}, pixel=True)
    dot = soft_tex(sc)
    P(sc, "VioletDust", "Back", 0.5, 50, 8.0, dot, (0.75, 0.6, 1.0, 0.6),
      {"h": 200, "direction": "Vector3(0, -1, 0)", "spread": 180.0, "initial_velocity_min": 2.0, "initial_velocity_max": 6.0,
       "gravity": "Vector3(0, 0, 0)", "scale_min": 0.04, "scale_max": 0.1}, add=True)
    sc.save("ambient/ambient_ozias.tscn")


def arena_elowen():
    sc = Scene(); base(sc)
    P(sc, "Petals", "Back", 0.0, 36, 9.0, img(sc, "petal"), (1.0, 1.0, 1.0, 1.0),
      {"h": 6, "direction": "Vector3(0.3, 1, 0)", "spread": 25.0, "initial_velocity_min": 8.0, "initial_velocity_max": 22.0,
       "gravity": "Vector3(5, 10, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -160.0, "angular_velocity_max": 160.0,
       "scale_min": 0.8, "scale_max": 1.3, "turbulence_enabled": "true", "turbulence_noise_strength": 4.0, "turbulence_noise_scale": 2.0,
       "turbulence_influence_min": 0.1, "turbulence_influence_max": 0.3}, pixel=True)
    P(sc, "PetalsNear", "Front", 0.0, 8, 6.0, img(sc, "petal"), (1.0, 1.0, 1.0, 1.0),
      {"h": 6, "direction": "Vector3(0.3, 1, 0)", "spread": 25.0, "initial_velocity_min": 15.0, "initial_velocity_max": 30.0,
       "gravity": "Vector3(6, 14, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -200.0, "angular_velocity_max": 200.0,
       "scale_min": 1.6, "scale_max": 2.2, "turbulence_enabled": "true", "turbulence_noise_strength": 5.0, "turbulence_noise_scale": 2.0,
       "turbulence_influence_min": 0.15, "turbulence_influence_max": 0.35}, pixel=True)
    P(sc, "Leaves", "Back", 0.0, 10, 9.0, img(sc, "leaf"), (1.0, 1.0, 1.0, 1.0),
      {"h": 6, "direction": "Vector3(0.4, 1, 0)", "spread": 30.0, "initial_velocity_min": 8.0, "initial_velocity_max": 18.0,
       "gravity": "Vector3(6, 9, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -120.0, "angular_velocity_max": 120.0,
       "scale_min": 1.0, "scale_max": 1.5, "turbulence_enabled": "true", "turbulence_noise_strength": 4.0, "turbulence_noise_scale": 2.0,
       "turbulence_influence_min": 0.1, "turbulence_influence_max": 0.3}, pixel=True)
    dot = soft_tex(sc)
    P(sc, "Pollen", "Back", 0.6, 50, 8.0, dot, (1.0, 0.95, 0.7, 0.7),
      {"h": 160, "direction": "Vector3(0, -1, 0)", "spread": 180.0, "initial_velocity_min": 2.0, "initial_velocity_max": 6.0,
       "gravity": "Vector3(0, 0, 0)", "scale_min": 0.04, "scale_max": 0.09}, add=True)
    sc.save("ambient/ambient_elowen.tscn")


def arena_gemeos():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    # metade esquerda: fogo (brasas a subir, cinza); metade direita: gelo (neve a cair)
    P(sc, "EmbersFire", "Back", 1.0, 60, 4.0, dot, (1.0, 0.55, 0.2, 1.0),
      {"h": 10, "direction": "Vector3(0.1, -1, 0)", "spread": 20.0, "initial_velocity_min": 25.0, "initial_velocity_max": 60.0,
       "gravity": "Vector3(4, -6, 0)", "scale_min": 0.04, "scale_max": 0.1, "turbulence_enabled": "true", "turbulence_noise_strength": 3.0,
       "turbulence_noise_scale": 2.0, "turbulence_influence_min": 0.1, "turbulence_influence_max": 0.25}, add=True, meta={"x0": 0.0, "x1": 0.5})
    P(sc, "AshFire", "Back", 0.0, 20, 8.0, img(sc, "ash"), (1.0, 1.0, 1.0, 0.9),
      {"h": 4, "direction": "Vector3(0.2, 1, 0)", "spread": 20.0, "initial_velocity_min": 6.0, "initial_velocity_max": 14.0,
       "gravity": "Vector3(3, 6, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -90.0, "angular_velocity_max": 90.0,
       "scale_min": 0.8, "scale_max": 1.2}, meta={"x0": 0.0, "x1": 0.5}, pixel=True)
    P(sc, "SnowIce", "Back", 0.0, 70, 8.0, img(sc, "snow"), (1.0, 1.0, 1.0, 1.0),
      {"h": 4, "direction": "Vector3(-0.2, 1, 0)", "spread": 15.0, "initial_velocity_min": 12.0, "initial_velocity_max": 28.0,
       "gravity": "Vector3(-3, 8, 0)", "scale_min": 0.7, "scale_max": 1.3, "turbulence_enabled": "true", "turbulence_noise_strength": 2.0,
       "turbulence_noise_scale": 2.0, "turbulence_influence_min": 0.05, "turbulence_influence_max": 0.2}, meta={"x0": 0.5, "x1": 1.0}, pixel=True)
    P(sc, "SnowNear", "Front", 0.0, 14, 5.0, img(sc, "snow"), (1.0, 1.0, 1.0, 1.0),
      {"h": 4, "direction": "Vector3(-0.2, 1, 0)", "spread": 15.0, "initial_velocity_min": 25.0, "initial_velocity_max": 45.0,
       "gravity": "Vector3(-4, 12, 0)", "scale_min": 1.6, "scale_max": 2.2}, meta={"x0": 0.5, "x1": 1.0}, pixel=True)
    P(sc, "EmbersNear", "Front", 1.0, 12, 3.0, dot, (1.0, 0.6, 0.25, 1.0),
      {"h": 10, "direction": "Vector3(0.1, -1, 0)", "spread": 25.0, "initial_velocity_min": 40.0, "initial_velocity_max": 80.0,
       "gravity": "Vector3(5, -8, 0)", "scale_min": 0.08, "scale_max": 0.16}, add=True, meta={"x0": 0.0, "x1": 0.5})
    sc.save("ambient/ambient_gemeos.tscn")


def arena_vael():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    P(sc, "Embers", "Back", 1.0, 80, 5.0, dot, (1.0, 0.5, 0.18, 1.0),
      {"h": 10, "direction": "Vector3(0.15, -1, 0)", "spread": 25.0, "initial_velocity_min": 25.0, "initial_velocity_max": 70.0,
       "gravity": "Vector3(5, -6, 0)", "scale_min": 0.04, "scale_max": 0.11, "turbulence_enabled": "true", "turbulence_noise_strength": 3.0,
       "turbulence_noise_scale": 2.0, "turbulence_influence_min": 0.1, "turbulence_influence_max": 0.3}, add=True)
    P(sc, "Ash", "Back", 0.0, 40, 9.0, img(sc, "ash"), (1.0, 1.0, 1.0, 0.85),
      {"h": 4, "direction": "Vector3(0.2, 1, 0)", "spread": 25.0, "initial_velocity_min": 5.0, "initial_velocity_max": 14.0,
       "gravity": "Vector3(3, 5, 0)", "angle_min": -180.0, "angle_max": 180.0, "angular_velocity_min": -90.0, "angular_velocity_max": 90.0,
       "scale_min": 0.8, "scale_max": 1.3}, pixel=True)
    P(sc, "EmbersNear", "Front", 1.0, 14, 3.5, dot, (1.0, 0.55, 0.2, 1.0),
      {"h": 10, "direction": "Vector3(0.1, -1, 0)", "spread": 25.0, "initial_velocity_min": 40.0, "initial_velocity_max": 90.0,
       "gravity": "Vector3(6, -8, 0)", "scale_min": 0.09, "scale_max": 0.17}, add=True)
    sc.save("ambient/ambient_vael.tscn")


def arena_corvin():
    sc = Scene(); base(sc)
    sc.node("Crows", "Node2D", "Back", {"script": sc.ext_res("Script", "res://ambient/crowflock.gd"), "every": 5.0, "flock": 6, "height": 0.25})
    shader_rect(sc, "Wind", "Front", "wind", 0.3,
                {"tint": C(1.0, 0.92, 0.9, 0.3), "lanes": 5.0, "speed": 1.2, "curl": 0.14, "width": 0.02, "gust_len": 0.35, "band_top": 0.1, "band_bottom": 0.85})
    sc.save("ambient/ambient_corvin.tscn")


def arena_mariposa():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    P(sc, "GlowMoths", "Back", 0.45, 22, 9.0, dot, (0.85, 1.0, 0.8, 0.9),
      {"h": 170, "direction": "Vector3(1, -0.3, 0)", "spread": 180.0, "initial_velocity_min": 6.0, "initial_velocity_max": 16.0,
       "gravity": "Vector3(0, 0, 0)", "scale_min": 0.12, "scale_max": 0.22, "turbulence_enabled": "true", "turbulence_noise_strength": 8.0,
       "turbulence_noise_scale": 1.5, "turbulence_influence_min": 0.3, "turbulence_influence_max": 0.6}, add=True)
    P(sc, "Pollen", "Back", 0.5, 70, 9.0, dot, (1.0, 0.95, 0.75, 0.7),
      {"h": 200, "direction": "Vector3(0, 1, 0)", "spread": 180.0, "initial_velocity_min": 2.0, "initial_velocity_max": 5.0,
       "gravity": "Vector3(0, 2, 0)", "scale_min": 0.03, "scale_max": 0.07}, add=True)
    sc.save("ambient/ambient_mariposa.tscn")


def arena_hilde():
    sc = Scene(); base(sc)
    dot = soft_tex(sc)
    spark = streak_tex(sc, 2, 8, True)
    P(sc, "ForgeSparks", "Back", 0.75, 40, 1.6, spark, (1.0, 0.7, 0.3, 1.0),
      {"h": 40, "direction": "Vector3(0, -1, 0)", "spread": 35.0, "initial_velocity_min": 60.0, "initial_velocity_max": 140.0,
       "gravity": "Vector3(0, 120, 0)", "particle_flag_align_y": "true", "scale_min": 0.5, "scale_max": 1.0}, add=True)
    P(sc, "Embers", "Back", 1.0, 50, 5.0, dot, (1.0, 0.55, 0.2, 1.0),
      {"h": 10, "direction": "Vector3(0.1, -1, 0)", "spread": 25.0, "initial_velocity_min": 20.0, "initial_velocity_max": 50.0,
       "gravity": "Vector3(3, -5, 0)", "scale_min": 0.04, "scale_max": 0.1}, add=True)
    sc.save("ambient/ambient_hilde.tscn")


def arena_automato():
    sc = Scene(); base(sc)
    dot = soft_tex(sc, 32, 32)
    spark = streak_tex(sc, 2, 8, True)
    P(sc, "Steam", "Back", 0.55, 26, 3.5, dot, (0.9, 0.88, 0.85, 0.28),
      {"h": 120, "direction": "Vector3(0, -1, 0)", "spread": 25.0, "initial_velocity_min": 15.0, "initial_velocity_max": 35.0,
       "gravity": "Vector3(4, -6, 0)", "scale_min": 1.2, "scale_max": 2.6, "turbulence_enabled": "true", "turbulence_noise_strength": 2.0,
       "turbulence_noise_scale": 2.0, "turbulence_influence_min": 0.05, "turbulence_influence_max": 0.15})
    P(sc, "Sparks", "Back", 0.85, 18, 1.2, spark, (1.0, 0.7, 0.3, 1.0),
      {"h": 20, "direction": "Vector3(0, -1, 0)", "spread": 40.0, "initial_velocity_min": 50.0, "initial_velocity_max": 110.0,
       "gravity": "Vector3(0, 160, 0)", "particle_flag_align_y": "true", "scale_min": 0.5, "scale_max": 1.0}, add=True)
    sc.save("ambient/ambient_automato.tscn")


if __name__ == "__main__":
    for f in [arena_ozias, arena_elowen, arena_gemeos, arena_vael, arena_corvin, arena_mariposa, arena_hilde, arena_automato]:
        f()
    os.makedirs("ambient", exist_ok=True)
    coveiro()
    coveiro_arena()
    sineiro()
    print("ok")
