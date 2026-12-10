"""Mede as juntas de um modelo em pose A ou T automaticamente (sem régua), para o esqueleto.py.
Tronco, pernas e cabeça: proporções do Cavaleiro (guerreiro_6) pela altura; largura das pernas e o braço inteiro
achados na malha (o braço vai do ombro até a ponta mais afastada; cotovelo e punho no meio da manga).
Também calcula quanto abaixar o braço (pose T ~ 80°, pose A ~ 30°).
Uso: blender-python juntas_auto.py -- <modelo.glb> <saida.json>"""
import sys, json, math, bpy, numpy as np
a = sys.argv[sys.argv.index('--') + 1:]
src, dst = a
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
body = max((o for o in bpy.data.objects if o.type == 'MESH'), key=lambda o: len(o.data.vertices))
M = body.matrix_world
P = np.array([(M @ v.co)[:] for v in body.data.vertices])
P -= [(P[:, 0].min() + P[:, 0].max()) / 2, (P[:, 1].min() + P[:, 1].max()) / 2, P[:, 2].min()]
H = P[:, 2].max(); s = H / 1.92
x, y, z = P.T
r = lambda v: [round(float(c), 3) for c in v]
# perna: centro do lado L na altura da canela (vestido: limita)
canela = (z > 0.15 * s) & (z < 0.40 * s) & (x > 0.02)
xl = float(np.clip(np.median(x[canela]) if canela.any() else 0.15 * s, 0.09 * s, 0.17 * s))
# ombro: proporção; ponta do braço: vértices mais afastados no lado L
ombro = np.array([0.20 * s, 0.0, 1.45 * s])
ponta_i = np.argsort(-x)[:20]
ponta = P[ponta_i].mean(0)
d = ponta - ombro; comp = np.linalg.norm(d); u = d / comp
def centro(f):   # centro da manga a uma fração do ombro até a ponta
	c = ombro + u * comp * f
	perto = (np.abs((P - c) @ u) < 0.025 * s) & (np.linalg.norm(np.cross(P - c, u), axis=1) < 0.12 * s)
	return P[perto].mean(0) if perto.sum() > 5 else c
cot = centro(0.45); pun = centro(0.80)
ang = math.degrees(math.atan2(ombro[2] - ponta[2], ponta[0] - ombro[0]))   # quanto o braço já desce
J = {
	"_nota": f"Gerado por juntas_auto.py (altura {H:.2f} m, braço {ang:.0f}° abaixo da horizontal).",
	"hips": [r([0, 0, 0.98 * s]), r([0, 0, 1.10 * s])], "spine": [r([0, 0, 1.10 * s]), r([0, 0, 1.30 * s])],
	"chest": [r([0, 0, 1.30 * s]), r([0, 0, 1.55 * s])], "neck": [r([0, 0, 1.55 * s]), r([0, -0.01, 1.64 * s])],
	"head": [r([0, -0.01, 1.64 * s]), r([0, -0.01, 1.90 * s])],
	"shoulderL": [r(ombro), r(cot)], "elbowL": [r(cot), r(pun)], "handL": [r(pun), r(ponta)],
	"thighL": [r([0.10 * s, 0, 0.95 * s]), r([xl, -0.02 * s, 0.57 * s])],
	"kneeL": [r([xl, -0.02 * s, 0.57 * s]), r([xl, 0.01 * s, 0.11 * s])],
	"footL": [r([xl, 0.01 * s, 0.11 * s]), r([xl, -0.13 * s, 0.02 * s])],
}
# braço inteiro termina ~82° abaixo da horizontal (quase reto, como a pose de descanso do Mixamo)
J["_braco_abaixar_graus"] = round(max(0.0, 82 - ang), 1)
J["_cotovelo_abrir_graus"] = 0
if ang < 20: J["_braco_x_todo"] = round(0.30 * s, 3)
if ang > 30: J["_braco_x_min"] = round(0.17 * s + max(0.0, xl - 0.15 * s), 3)
json.dump(J, open(dst, 'w'), indent=1)
print('juntas', dst, 'ângulo do braço', round(ang), 'perna x', round(xl, 3))
