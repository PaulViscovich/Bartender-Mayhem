class_name PatronRig
extends Node3D

# Seamless 3D volumetric skinned articulated character rig for Godot 4.8 (Web + Android).
# Builds ONE continuous, watertight, distance-field-sculpted 3D ArrayMesh with smooth 4-bone
# skinning weights bound to an 11-bone Skeleton3D — eliminating all neck pinching, blocky
# shoulders, melted faces, and hand artifacts. Cached per (theme, variant, height).

const MOTION = preload("res://scripts/patron_motion.gdshader")

# Calibrated normalized joint heights per costume: (shoulder_y, elbow_y, wrist_y, hip_split_y).
const JOINTS = [
	Vector4(.235, .400, .559, .520), Vector4(.208, .395, .556, .510),
	Vector4(.202, .381, .562, .505), Vector4(.202, .391, .570, .500),
	Vector4(.194, .374, .532, .485), Vector4(.213, .389, .559, .507),
	Vector4(.198, .378, .537, .505), Vector4(.199, .373, .529, .500),
	Vector4(.197, .390, .567, .510), Vector4(.190, .383, .562, .502),
	Vector4(.194, .385, .553, .504), Vector4(.191, .381, .546, .510),
	Vector4(.198, .393, .568, .515), Vector4(.194, .379, .560, .505),
	Vector4(.201, .388, .567, .500), Vector4(.210, .395, .566, .710),
]

const REG_EMPTY := -1
const REG_BODY := 0
const REG_ARM_L := 1
const REG_ARM_R := 2
const REG_LEG_L := 3
const REG_LEG_R := 4

const B_PELVIS := 0
const B_TORSO := 1
const B_HEAD := 2
const B_UPPER_L := 3
const B_FORE_L := 4
const B_UPPER_R := 5
const B_FORE_R := 6
const B_THIGH_L := 7
const B_SHIN_L := 8
const B_THIGH_R := 9
const B_SHIN_R := 10

const BONE_NAMES := [
	"Pelvis", "Torso", "Head",
	"UpperArmL", "ForeArmL", "UpperArmR", "ForeArmR",
	"ThighL", "ShinL", "ThighR", "ShinR",
]
const BONE_PARENTS := [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]

static var rig_cache: Dictionary = {}
static var baked_loads: int = 0
static var runtime_builds: int = 0
const BAKED_DIR = "res://assets/baked_rigs/"
# Version the baked representation alongside the existing cache key. The bake
# script regenerates all resources with the same algorithm on every export.
static func baked_path(theme:int, variant:int, height:float)->String:
	return BAKED_DIR+"v5_%d_%d_%d.res"%[theme,variant,roundi(height*100.)]

static func standard_height(variant:int)->float:
	return 2.46 if variant==0 else 2.35

static func warm_variant(theme:int,variant:int)->Texture2D:
	var art:Texture2D=load("res://assets/realistic/patron_%d_%d.webp"%[theme,variant])
	_get_or_build_rig(art,standard_height(variant),theme,variant)
	return art


var texture: Texture2D
var figure_size: Vector2 = Vector2(0.8, 2.4)
var joints: Vector4 = Vector4(.20, .39, .56, .51)
# Preserves 3 materials and 3 direct root subtrees (BodyRoot, HeadRoot, LegsRoot) for CI compatibility.
var materials: Array[ShaderMaterial] = []
var playfield_readability:float=-1.
var mesh_nodes: Array[MeshInstance3D] = []

var body_root: Node3D
var skeleton: Skeleton3D
var pelvis: Node3D
var torso: Node3D
var head_root: Node3D
var legs_root: Node3D
var shoulder_l: Node3D
var elbow_l: Node3D
var hand_socket_l: Node3D
var shoulder_r: Node3D
var elbow_r: Node3D
var hand_socket_r: Node3D
var hip_l: Node3D
var knee_l: Node3D
var hip_r: Node3D
var knee_r: Node3D

var pelvis_base_y: float = 1.2
var neck_base_y: float = 1.95
var has_skirt: bool = false

var elapsed: float = 0.0
var phase: float = 0.0
var walk: float = 0.0
var sway: float = 0.0
var breath: float = 0.0
var head_tilt: float = 0.0
var head_nod: float = 0.0
var left_pose: Vector3 = Vector3.ZERO
var right_pose: Vector3 = Vector3.ZERO
var mood: String = "idle"
var pose_target: String = "idle"
var seed_offset: float = 0.0

static func _sample_alpha(img: Image, w: int, h: int, u: float, v: float) -> float:
	if img == null or w <= 2 or h <= 2:
		var dx: float = absf(u - 0.5)
		if v < 0.02 or v > 0.98:
			return 0.0
		if v < 0.16:
			return 1.0 if dx < 0.14 else 0.0
		if v < 0.55:
			return 1.0 if dx < 0.36 else 0.0
		return 1.0 if (dx > 0.03 and dx < 0.24) else 0.0
	var x: int = clampi(int(round(clampf(u, 0.0, 1.0) * float(w - 1))), 0, w - 1)
	var y: int = clampi(int(round(clampf(v, 0.0, 1.0) * float(h - 1))), 0, h - 1)
	return img.get_pixel(x, y).a

static func _nodes_compatible(r_a: int, r_b: int, quad_top_row: int, armpit_row: int, crotch_row: int) -> bool:
	if r_a == REG_EMPTY or r_b == REG_EMPTY:
		return false
	if r_a == r_b:
		return true
	var is_body_arm: bool = (
		(r_a == REG_BODY and (r_b == REG_ARM_L or r_b == REG_ARM_R)) or
		(r_b == REG_BODY and (r_a == REG_ARM_L or r_a == REG_ARM_R))
	)
	if is_body_arm:
		return quad_top_row < armpit_row
	var is_body_leg: bool = (
		(r_a == REG_BODY and (r_b == REG_LEG_L or r_b == REG_LEG_R)) or
		(r_b == REG_BODY and (r_a == REG_LEG_L or r_a == REG_LEG_R))
	)
	if is_body_leg:
		return quad_top_row < crotch_row
	return false

static func _get_or_build_rig(art: Texture2D, height: float, theme: int, variant: int) -> Dictionary:
	var key: String = "v5_skinned_%d:%d:%.2f" % [theme, variant, height]
	if rig_cache.has(key):
		return rig_cache[key]

	var path:=baked_path(theme,variant,height)
	if ResourceLoader.exists(path):
		var baked:=ResourceLoader.load(path)
		if baked!=null and baked.has_meta("rig"):
			var entry:Dictionary=baked.get_meta("rig")
			if entry.has("mesh") and entry.has("skin") and entry.has("bone_local"):
				rig_cache[key]=entry
				baked_loads+=1
				return entry
	return _build_rig(art,height,theme,variant)

# Native offline bake path and development-only fallback. Never re-sculpt a
# production character if the corresponding exported resource is available.
static func _build_rig(art:Texture2D,height:float,theme:int,variant:int)->Dictionary:
	var key: String = "v5_skinned_%d:%d:%.2f" % [theme, variant, height]
	runtime_builds+=1
	var j: Vector4 = JOINTS[theme * 2 + variant]
	var fig_h: float = height
	var fig_w: float = height * float(art.get_width()) / maxf(1.0, float(art.get_height()))
	var skirt: bool = j.w > 0.60

	var img: Image = art.get_image()
	if img != null and img.is_compressed():
		if img.decompress() != OK:
			img = null
	var w: int = img.get_width() if img != null else 0
	var h: int = img.get_height() if img != null else 0

	var hair_col := Color(0.18, 0.14, 0.12)
	var crown_uv := Vector2(0.5, 0.045)
	var garment_col := Color(0.24, 0.21, 0.19)
	if img != null and w > 8 and h > 8:
		var hc := Vector3.ZERO
		var hn: int = 0
		for y in range(int(h * 0.015), int(h * 0.085)):
			for x in range(int(w * 0.34), int(w * 0.66), 2):
				var p: Color = img.get_pixel(x, y)
				if p.a > 0.82:
					hc += Vector3(p.r, p.g, p.b)
					if hn == 0:
						crown_uv = Vector2(float(x) / float(w), float(y) / float(h))
					hn += 1
		if hn > 0:
			hair_col = Color(hc.x / hn, hc.y / hn, hc.z / hn)

		var gc := Vector3.ZERO
		var gn: int = 0
		for y in range(int(h * 0.24), int(h * 0.42), 2):
			for band in [Vector2(0.26, 0.39), Vector2(0.61, 0.74)]:
				for x in range(int(w * band.x), int(w * band.y), 2):
					var p: Color = img.get_pixel(x, y)
					if p.a > 0.85:
						gc += Vector3(p.r, p.g, p.b)
						gn += 1
		if gn > 0:
			garment_col = Color(gc.x / gn, gc.y / gn, gc.z / gn)

	var shoulder_v: float = j.x
	var elbow_v: float = j.y
	var wrist_v: float = j.z
	var hip_v: float = j.w
	var chin_v: float = maxf(0.115, shoulder_v - 0.068)
	var neck_v: float = maxf(0.142, shoulder_v - 0.036)
	var armpit_v: float = shoulder_v + 0.082
	var pelvis_v: float = 0.50 if skirt else hip_v
	var knee_v: float = lerpf(hip_v, 0.94, 0.34 if skirt else 0.48)

	var gx: int = 48
	var gy: int = 112
	var cols: int = gx + 1
	var rows: int = gy + 1
	var total: int = cols * rows
	var dx: float = fig_w / float(gx)
	var dy: float = fig_h / float(gy)
	var dd: float = sqrt(dx * dx + dy * dy)

	var alpha_grid := PackedFloat32Array(); alpha_grid.resize(total)
	var solid := PackedByteArray(); solid.resize(total)
	var du: float = 0.35 / float(gx)
	var dv: float = 0.35 / float(gy)
	for iy in range(rows):
		var v: float = float(iy) / float(gy)
		for ix in range(cols):
			var u: float = float(ix) / float(gx)
			var a: float = (
				_sample_alpha(img, w, h, u, v) * 0.40 +
				_sample_alpha(img, w, h, u - du, v) * 0.15 +
				_sample_alpha(img, w, h, u + du, v) * 0.15 +
				_sample_alpha(img, w, h, u, v - dv) * 0.15 +
				_sample_alpha(img, w, h, u, v + dv) * 0.15
			)
			var p: int = iy * cols + ix
			alpha_grid[p] = a
			solid[p] = 1 if (ix > 0 and ix < gx and iy > 0 and iy < gy and a >= 0.45) else 0

	for iy in range(1, gy):
		for ix in range(1, gx):
			var p: int = iy * cols + ix
			if solid[p] == 0:
				continue
			if solid[p - 1] + solid[p + 1] + solid[p - cols] + solid[p + cols] <= 1:
				solid[p] = 0

	var hand_end_v: float = wrist_v + 0.012
	var h_scan_start: int = int((wrist_v - 0.06) * float(gy))
	var h_scan_end: int = mini(gy - 2, int((wrist_v + 0.045) * float(gy)))
	for iy in range(h_scan_start, h_scan_end + 1):
		var found: bool = false
		for ix in range(1, int(0.20 * float(gx)) + 1):
			if solid[iy * cols + ix] > 0:
				found = true
				break
		if not found:
			for ix in range(int(0.80 * float(gx)), gx):
				if solid[iy * cols + ix] > 0:
					found = true
					break
		if found:
			hand_end_v = float(iy) / float(gy)

	var armpit_row: int = int(round(armpit_v * float(gy)))
	var hand_end_row: int = mini(gy - 2, int(ceil((hand_end_v + 0.008) * float(gy))))
	var crotch_row: int = int(round((hip_v + (0.01 if skirt else 0.012)) * float(gy)))

	var split_u_l := PackedFloat32Array(); split_u_l.resize(rows); split_u_l.fill(0.23)
	var split_u_r := PackedFloat32Array(); split_u_r.resize(rows); split_u_r.fill(0.77)
	for side in [-1, 1]:
		var out_arr: PackedFloat32Array = split_u_l if side < 0 else split_u_r
		var has_gap := PackedByteArray(); has_gap.resize(rows)
		var gap_val := PackedFloat32Array(); gap_val.resize(rows)
		var x_start: int = maxi(2, int(floor((0.13 if side < 0 else 0.66) * float(gx))))
		var x_end: int = mini(gx - 2, int(ceil((0.34 if side < 0 else 0.87) * float(gx))))
		for iy in range(armpit_row, hand_end_row + 1):
			var best_s: int = -1
			var best_e: int = -1
			var cur_s: int = -1
			for ix in range(x_start, x_end + 1):
				if solid[iy * cols + ix] == 0:
					if cur_s < 0:
						cur_s = ix
				elif cur_s >= 0:
					var cur_e: int = ix - 1
					var has_outer: bool = false
					if side < 0:
						for ox in range(1, cur_s):
							if solid[iy * cols + ox] > 0:
								has_outer = true; break
					else:
						for ox in range(cur_e + 1, gx):
							if solid[iy * cols + ox] > 0:
								has_outer = true; break
					if has_outer and (best_s < 0 or cur_e - cur_s > best_e - best_s):
						best_s = cur_s; best_e = cur_e
					cur_s = -1
			if best_s >= 0:
				has_gap[iy] = 1
				gap_val[iy] = (float(best_s + best_e) * 0.5) / float(gx)

		var first_gap: int = -1
		for iy in range(armpit_row, hand_end_row + 1):
			if has_gap[iy] > 0:
				first_gap = iy; break
		var def_u: float = 0.22 if side < 0 else 0.78
		var anchor_u: float = gap_val[first_gap] if first_gap >= 0 else def_u
		for iy in range(armpit_row, hand_end_row + 1):
			if has_gap[iy] > 0:
				out_arr[iy] = gap_val[iy]
			elif first_gap >= 0 and iy < first_gap:
				var t: float = float(iy - armpit_row) / float(maxi(1, first_gap - armpit_row))
				var top_u: float = clampf(anchor_u + 0.025, 0.20, 0.29) if side < 0 else clampf(anchor_u - 0.025, 0.71, 0.80)
				out_arr[iy] = lerpf(top_u, anchor_u, t)
			else:
				out_arr[iy] = out_arr[iy - 1] if iy > armpit_row else def_u
		for _p in range(2):
			for iy in range(armpit_row + 1, hand_end_row):
				if has_gap[iy] == 0:
					out_arr[iy] = out_arr[iy - 1] * 0.25 + out_arr[iy] * 0.5 + out_arr[iy + 1] * 0.25
		if side < 0:
			split_u_l = out_arr
		else:
			split_u_r = out_arr

	var region := PackedInt32Array(); region.resize(total); region.fill(REG_EMPTY)
	for iy in range(1, gy):
		for ix in range(1, gx):
			var p: int = iy * cols + ix
			if solid[p] == 0:
				continue
			var u: float = float(ix) / float(gx)
			if iy >= armpit_row and iy <= hand_end_row:
				if u < split_u_l[iy]:
					region[p] = REG_ARM_L; continue
				if u > split_u_r[iy]:
					region[p] = REG_ARM_R; continue
			if iy >= crotch_row:
				region[p] = REG_LEG_L if u < 0.5 else REG_LEG_R
				continue
			region[p] = REG_BODY

	var quad_active := PackedByteArray(); quad_active.resize(gx * gy)
	var node_used := PackedByteArray(); node_used.resize(total)
	for iy in range(gy):
		for ix in range(gx):
			var p00: int = iy * cols + ix
			var p10: int = p00 + 1
			var p01: int = p00 + cols
			var p11: int = p01 + 1
			var r00: int = region[p00]; var r10: int = region[p10]
			var r01: int = region[p01]; var r11: int = region[p11]
			if (
				r00 != REG_EMPTY and r10 != REG_EMPTY and r01 != REG_EMPTY and r11 != REG_EMPTY and
				_nodes_compatible(r00, r10, iy, armpit_row, crotch_row) and
				_nodes_compatible(r00, r01, iy, armpit_row, crotch_row) and
				_nodes_compatible(r10, r11, iy, armpit_row, crotch_row) and
				_nodes_compatible(r01, r11, iy, armpit_row, crotch_row) and
				_nodes_compatible(r00, r11, iy, armpit_row, crotch_row) and
				_nodes_compatible(r10, r01, iy, armpit_row, crotch_row)
			):
				quad_active[iy * gx + ix] = 1
				node_used[p00] = 1; node_used[p10] = 1; node_used[p01] = 1; node_used[p11] = 1

	var is_boundary := PackedByteArray(); is_boundary.resize(total)
	var is_ext_edge := PackedByteArray(); is_ext_edge.resize(total)
	for iy in range(1, gy):
		for ix in range(1, gx):
			var p: int = iy * cols + ix
			if node_used[p] == 0:
				continue
			if not (
				quad_active[(iy - 1) * gx + (ix - 1)] > 0 and
				quad_active[(iy - 1) * gx + ix] > 0 and
				quad_active[iy * gx + (ix - 1)] > 0 and
				quad_active[iy * gx + ix] > 0
			):
				is_boundary[p] = 1
				if solid[p - 1] == 0 or solid[p + 1] == 0 or solid[p - cols] == 0 or solid[p + cols] == 0:
					is_ext_edge[p] = 1

	var node_x := PackedFloat32Array(); node_x.resize(total)
	var node_y := PackedFloat32Array(); node_y.resize(total)
	for iy in range(rows):
		var y_val: float = (1.0 - float(iy) / float(gy)) * fig_h
		for ix in range(cols):
			var p: int = iy * cols + ix
			node_x[p] = (float(ix) / float(gx) - 0.5) * fig_w
			node_y[p] = y_val

	for iy in range(1, gy):
		for ix in range(1, gx):
			var p: int = iy * cols + ix
			if is_ext_edge[p] == 0:
				continue
			var gxa: float = alpha_grid[p + 1] - alpha_grid[p - 1]
			var gya: float = alpha_grid[p + cols] - alpha_grid[p - cols]
			var glen: float = sqrt(gxa * gxa + gya * gya)
			if glen > 0.08:
				var diff: float = clampf((0.45 - alpha_grid[p]) / glen, -0.42, 0.42)
				node_x[p] += (gxa / glen) * diff * dx
				node_y[p] -= (gya / glen) * diff * dy

	# Directed boundary half-edges for watertight rim stitching + contour smoothing
	var edge_dict: Dictionary = {}
	for iy in range(gy):
		for ix in range(gx):
			if quad_active[iy * gx + ix] == 0:
				continue
			var p00: int = iy * cols + ix
			var p10: int = p00 + 1
			var p01: int = p00 + cols
			var p11: int = p01 + 1
			edge_dict[p00 * total + p01] = true
			edge_dict[p01 * total + p11] = true
			edge_dict[p11 * total + p10] = true
			edge_dict[p10 * total + p00] = true

	var boundary_edges: Array = []
	var next_b := PackedInt32Array(); next_b.resize(total); next_b.fill(-1)
	var prev_b := PackedInt32Array(); prev_b.resize(total); prev_b.fill(-1)
	for ek in edge_dict.keys():
		var a: int = int(ek) / total
		var b: int = int(ek) - a * total
		if not edge_dict.has(b * total + a):
			boundary_edges.append(Vector2i(a, b))
			next_b[a] = b
			prev_b[b] = a

	for _pass in range(2):
		var tx: PackedFloat32Array = node_x.duplicate()
		var ty: PackedFloat32Array = node_y.duplicate()
		for p in range(total):
			if is_ext_edge[p] == 0:
				continue
			var prv: int = prev_b[p]; var nxt: int = next_b[p]
			if prv >= 0 and nxt >= 0 and is_ext_edge[prv] > 0 and is_ext_edge[nxt] > 0:
				tx[p] = node_x[p] * 0.56 + (node_x[prv] + node_x[nxt]) * 0.22
				ty[p] = node_y[p] * 0.56 + (node_y[prv] + node_y[nxt]) * 0.22
		node_x = tx; node_y = ty

	# 2-Pass Metric Chamfer Distance Transform
	var dist := PackedFloat32Array(); dist.resize(total)
	for p in range(total):
		dist[p] = 999.0 if (node_used[p] > 0 and is_boundary[p] == 0) else 0.0
	for iy in range(1, gy):
		for ix in range(1, gx):
			var p: int = iy * cols + ix
			if node_used[p] == 0 or is_boundary[p] > 0:
				continue
			var d: float = dist[p]
			var r: int = region[p]
			if _nodes_compatible(r, region[p - 1], iy, armpit_row, crotch_row): d = minf(d, dist[p - 1] + dx)
			if _nodes_compatible(r, region[p - cols], iy - 1, armpit_row, crotch_row): d = minf(d, dist[p - cols] + dy)
			if _nodes_compatible(r, region[p - cols - 1], iy - 1, armpit_row, crotch_row): d = minf(d, dist[p - cols - 1] + dd)
			if _nodes_compatible(r, region[p - cols + 1], iy - 1, armpit_row, crotch_row): d = minf(d, dist[p - cols + 1] + dd)
			dist[p] = d
	for iy in range(gy - 1, 0, -1):
		for ix in range(gx - 1, 0, -1):
			var p: int = iy * cols + ix
			if node_used[p] == 0 or is_boundary[p] > 0:
				continue
			var d: float = dist[p]
			var r: int = region[p]
			if _nodes_compatible(r, region[p + 1], iy, armpit_row, crotch_row): d = minf(d, dist[p + 1] + dx)
			if _nodes_compatible(r, region[p + cols], iy, armpit_row, crotch_row): d = minf(d, dist[p + cols] + dy)
			if _nodes_compatible(r, region[p + cols + 1], iy, armpit_row, crotch_row): d = minf(d, dist[p + cols + 1] + dd)
			if _nodes_compatible(r, region[p + cols - 1], iy, armpit_row, crotch_row): d = minf(d, dist[p + cols - 1] + dd)
			dist[p] = d

	# Anatomical 3D depth sculpting
	var z_half := PackedFloat32Array(); z_half.resize(total)
	var z_center := PackedFloat32Array(); z_center.resize(total)
	var face_mid_v: float = chin_v * 0.58
	var bevel_z: float = 0.006
	for iy in range(rows):
		var v: float = float(iy) / float(gy)
		for ix in range(cols):
			var p: int = iy * cols + ix
			if node_used[p] == 0:
				continue
			var u: float = float(ix) / float(gx)
			var r: int = region[p]
			var d: float = dist[p]
			var r_ref: float = fig_w * 0.14
			var z_max: float = 0.12
			var z_off: float = 0.0

			if r == REG_ARM_L or r == REG_ARM_R:
				var hand_t: float = smoothstep(wrist_v - 0.068, wrist_v - 0.014, v)
				var tip_t: float = smoothstep(wrist_v - 0.014, hand_end_v, v)
				r_ref = lerpf(fig_w * 0.062, fig_w * 0.044, hand_t)
				z_max = lerpf(0.056, 0.025, hand_t) * lerpf(1.0, 0.72, tip_t)
				z_off = hand_t * 0.008
			elif r == REG_LEG_L or r == REG_LEG_R:
				var foot_t: float = smoothstep(0.89, 0.985, v)
				r_ref = fig_w * 0.085
				z_max = lerpf(0.072, 0.090, foot_t)
				z_off = foot_t * 0.042
			else:
				var neck_bell: float = exp(-pow((v - neck_v) / 0.032, 2.0))
				var chest_bell: float = exp(-pow((v - (shoulder_v + 0.095)) / 0.095, 2.0))
				var waist_bell: float = exp(-pow((v - 0.39) / 0.065, 2.0))
				var skirt_bell: float = smoothstep(0.42, hip_v, v) * 0.042 if skirt else 0.0
				var head_mask: float = 1.0 - smoothstep(chin_v - 0.01, neck_v + 0.018, v)
				var sh_arm_t: float = clampf(
					smoothstep(shoulder_v - 0.02, armpit_v, v) *
					(smoothstep(0.32, 0.16, u) + smoothstep(0.68, 0.84, u)),
					0.0, 1.0
				)
				var body_r: float = lerpf(fig_w * 0.17, fig_w * 0.135, head_mask) * (1.0 - neck_bell * 0.22)
				var body_z: float = lerpf(0.118 + chest_bell * 0.022 - waist_bell * 0.012 + skirt_bell, 0.134, head_mask) * (1.0 - neck_bell * 0.34)
				r_ref = lerpf(body_r, fig_w * 0.068, sh_arm_t)
				z_max = lerpf(body_z, 0.062, sh_arm_t)
				var face_relief: float = head_mask * 0.020 * exp(-pow((u - 0.5) / 0.11, 2.0) - pow((v - face_mid_v) / 0.055, 2.0))
				z_off = face_relief - neck_bell * 0.010 + chest_bell * 0.014

			if is_boundary[p] > 0:
				z_half[p] = bevel_z
				z_center[p] = z_off * 0.35
			else:
				var dn: float = clampf(d / maxf(0.016, r_ref), 0.0, 1.0)
				var dome: float = sqrt(maxf(0.0, 2.0 * dn - dn * dn))
				z_half[p] = bevel_z + maxf(0.0, z_max - bevel_z) * dome
				z_center[p] = z_off * dome

	for _pass in range(2):
		var tzh: PackedFloat32Array = z_half.duplicate()
		var tzc: PackedFloat32Array = z_center.duplicate()
		for iy in range(1, gy):
			for ix in range(1, gx):
				var p: int = iy * cols + ix
				if node_used[p] == 0 or is_boundary[p] > 0:
					continue
				var r: int = region[p]
				var sh_sum: float = z_half[p] * 4.0
				var sc_sum: float = z_center[p] * 4.0
				var w_sum: float = 4.0
				if node_used[p - 1] > 0 and _nodes_compatible(r, region[p - 1], iy, armpit_row, crotch_row):
					sh_sum += z_half[p - 1]; sc_sum += z_center[p - 1]; w_sum += 1.0
				if node_used[p + 1] > 0 and _nodes_compatible(r, region[p + 1], iy, armpit_row, crotch_row):
					sh_sum += z_half[p + 1]; sc_sum += z_center[p + 1]; w_sum += 1.0
				if node_used[p - cols] > 0 and _nodes_compatible(r, region[p - cols], iy - 1, armpit_row, crotch_row):
					sh_sum += z_half[p - cols]; sc_sum += z_center[p - cols]; w_sum += 1.0
				if node_used[p + cols] > 0 and _nodes_compatible(r, region[p + cols], iy, armpit_row, crotch_row):
					sh_sum += z_half[p + cols]; sc_sum += z_center[p + cols]; w_sum += 1.0
				tzh[p] = sh_sum / w_sum; tzc[p] = sc_sum / w_sum
		z_half = tzh; z_center = tzc

	# Exact skeleton joint locations
	var mean_x := func(target_reg: int, target_v: float, fallback_u: float) -> float:
		var iy_c: int = clampi(int(round(target_v * float(gy))), 1, gy - 1)
		var sx: float = 0.0
		var cnt: int = 0
		for dr in range(-1, 2):
			var ry: int = clampi(iy_c + dr, 1, gy - 1)
			for ix in range(1, gx):
				var p: int = ry * cols + ix
				if node_used[p] > 0 and region[p] == target_reg:
					sx += node_x[p]; cnt += 1
		return sx / float(cnt) if cnt > 0 else (fallback_u - 0.5) * fig_w

	var palm_v: float = lerpf(wrist_v - 0.055, hand_end_v, 0.48)
	var pelvis_pos := Vector3(0.0, (1.0 - pelvis_v) * fig_h, 0.0)
	var neck_pos := Vector3(0.0, (1.0 - neck_v) * fig_h, 0.0)
	var sh_l := Vector3(lerpf(mean_x.call(REG_ARM_L, armpit_v + 0.01, 0.16), -fig_w * 0.24, 0.28), (1.0 - (shoulder_v + 0.025)) * fig_h, 0.0)
	var el_l := Vector3(mean_x.call(REG_ARM_L, elbow_v, 0.11), (1.0 - elbow_v) * fig_h, 0.0)
	var ha_l := Vector3(mean_x.call(REG_ARM_L, palm_v, 0.10), (1.0 - palm_v) * fig_h, 0.032)
	var sh_r := Vector3(lerpf(mean_x.call(REG_ARM_R, armpit_v + 0.01, 0.84), fig_w * 0.24, 0.28), (1.0 - (shoulder_v + 0.025)) * fig_h, 0.0)
	var el_r := Vector3(mean_x.call(REG_ARM_R, elbow_v, 0.89), (1.0 - elbow_v) * fig_h, 0.0)
	var ha_r := Vector3(mean_x.call(REG_ARM_R, palm_v, 0.90), (1.0 - palm_v) * fig_h, 0.032)
	var hip_l_p := Vector3(mean_x.call(REG_LEG_L, hip_v + 0.03, 0.37), (1.0 - (hip_v + 0.01)) * fig_h, 0.0)
	var kn_l_p := Vector3(mean_x.call(REG_LEG_L, knee_v, 0.365), (1.0 - knee_v) * fig_h, 0.0)
	var hip_r_p := Vector3(mean_x.call(REG_LEG_R, hip_v + 0.03, 0.63), (1.0 - (hip_v + 0.01)) * fig_h, 0.0)
	var kn_r_p := Vector3(mean_x.call(REG_LEG_R, knee_v, 0.635), (1.0 - knee_v) * fig_h, 0.0)

	# Build vertices + 4-bone smooth skinning arrays
	var front_idx := PackedInt32Array(); front_idx.resize(total); front_idx.fill(-1)
	var back_idx := PackedInt32Array(); back_idx.resize(total); back_idx.fill(-1)
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var indices := PackedInt32Array()

	var split_top_l: float = split_u_l[armpit_row]
	var split_top_r: float = split_u_r[armpit_row]

	for iy in range(rows):
		for ix in range(cols):
			var p: int = iy * cols + ix
			if node_used[p] == 0:
				continue
			var x: float = node_x[p]
			var y: float = node_y[p]
			var u: float = clampf(x / fig_w + 0.5, 0.002, 0.998)
			var v: float = clampf(1.0 - y / fig_h, 0.002, 0.998)
			var r: int = region[p]
			var is_head: float = 1.0 - smoothstep(neck_v - 0.018, neck_v + 0.022, v) if r == REG_BODY else 0.0
			var is_limb: float = 0.0 if r == REG_BODY else 1.0

			var b0: int = B_TORSO; var b1: int = 0; var b2: int = 0; var b3: int = 0
			var w0: float = 0.0; var w1: float = 0.0; var w2: float = 0.0; var w3: float = 0.0
			if r == REG_BODY:
				var hw: float = 1.0 - smoothstep(chin_v - 0.015, neck_v + 0.032, v)
				var pw: float = smoothstep(pelvis_v - 0.075, pelvis_v + 0.018, v)
				var tw: float = maxf(0.0, 1.0 - hw - pw)
				var aw: float = 0.0
				var ab: int = B_UPPER_L
				if v >= shoulder_v - 0.025 and v <= armpit_v + 0.012:
					var vf: float = smoothstep(shoulder_v - 0.025, armpit_v, v)
					if u < split_top_l + 0.045:
						aw = tw * smoothstep(split_top_l + 0.045, split_top_l - 0.055, u) * vf * 0.72
						tw -= aw; ab = B_UPPER_L
					elif u > split_top_r - 0.045:
						aw = tw * smoothstep(split_top_r - 0.045, split_top_r + 0.055, u) * vf * 0.72
						tw -= aw; ab = B_UPPER_R
				b0 = B_TORSO; w0 = tw; b1 = B_HEAD; w1 = hw; b2 = B_PELVIS; w2 = pw; b3 = ab; w3 = aw
			elif r == REG_ARM_L or r == REG_ARM_R:
				var tw2: float = (1.0 - smoothstep(armpit_v, armpit_v + 0.026, v)) * 0.24
				var fw: float = smoothstep(elbow_v - 0.032, elbow_v + 0.032, v)
				b0 = B_TORSO; w0 = tw2
				b1 = B_UPPER_L if r == REG_ARM_L else B_UPPER_R; w1 = (1.0 - tw2) * (1.0 - fw)
				b2 = B_FORE_L if r == REG_ARM_L else B_FORE_R; w2 = (1.0 - tw2) * fw
			else:
				var pw2: float = (1.0 - smoothstep(hip_v + 0.008, hip_v + 0.055, v)) * 0.42
				var sw: float = smoothstep(knee_v - 0.036, knee_v + 0.036, v)
				b0 = B_PELVIS; w0 = pw2
				b1 = B_THIGH_L if r == REG_LEG_L else B_THIGH_R; w1 = (1.0 - pw2) * (1.0 - sw)
				b2 = B_SHIN_L if r == REG_LEG_L else B_SHIN_R; w2 = (1.0 - pw2) * sw

			var wsum: float = w0 + w1 + w2 + w3
			if wsum > 0.0001:
				var inv: float = 1.0 / wsum
				w0 *= inv; w1 *= inv; w2 *= inv; w3 *= inv
			else:
				b0 = B_TORSO; w0 = 1.0

			front_idx[p] = verts.size()
			verts.append(Vector3(x, y, z_center[p] + z_half[p]))
			uvs.append(Vector2(u, v))
			colors.append(Color(1.0, is_head, is_limb, 1.0))
			bones.append_array(PackedInt32Array([b0, b1, b2, b3]))
			weights.append_array(PackedFloat32Array([w0, w1, w2, w3]))

			back_idx[p] = verts.size()
			verts.append(Vector3(x, y, z_center[p] - z_half[p]))
			uvs.append(Vector2(u, v))
			colors.append(Color(0.0, is_head, is_limb, 1.0))
			bones.append_array(PackedInt32Array([b0, b1, b2, b3]))
			weights.append_array(PackedFloat32Array([w0, w1, w2, w3]))

	# Godot 4 clockwise front-face winding
	for iy in range(gy):
		for ix in range(gx):
			if quad_active[iy * gx + ix] == 0:
				continue
			var p00: int = iy * cols + ix
			var p10: int = p00 + 1
			var p01: int = p00 + cols
			var p11: int = p01 + 1
			var f00: int = front_idx[p00]; var f10: int = front_idx[p10]
			var f01: int = front_idx[p01]; var f11: int = front_idx[p11]
			indices.append_array(PackedInt32Array([f00, f10, f01, f10, f11, f01]))
			var b00: int = back_idx[p00]; var b10: int = back_idx[p10]
			var b01: int = back_idx[p01]; var b11: int = back_idx[p11]
			indices.append_array(PackedInt32Array([b00, b01, b10, b10, b01, b11]))

	for edge in boundary_edges:
		var fa: int = front_idx[edge.x]; var fb: int = front_idx[edge.y]
		var ba: int = back_idx[edge.x]; var bb: int = back_idx[edge.y]
		if fa >= 0 and fb >= 0 and ba >= 0 and bb >= 0:
			indices.append_array(PackedInt32Array([fa, fb, ba, fb, bb, ba]))

	# Area-weighted smooth vertex normals (matching Godot CW winding)
	var norms := PackedVector3Array()
	norms.resize(verts.size())
	norms.fill(Vector3.ZERO)
	for ti in range(0, indices.size(), 3):
		var i0: int = indices[ti]; var i1: int = indices[ti + 1]; var i2: int = indices[ti + 2]
		var fn: Vector3 = (verts[i2] - verts[i0]).cross(verts[i1] - verts[i0])
		norms[i0] += fn; norms[i1] += fn; norms[i2] += fn
	for vi in range(norms.size()):
		norms[vi] = norms[vi].normalized() if norms[vi].length_squared() > 1e-8 else Vector3.BACK

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var bone_world_pos: Array[Vector3] = [
		pelvis_pos, pelvis_pos, neck_pos,
		sh_l, el_l, sh_r, el_r,
		hip_l_p, kn_l_p, hip_r_p, kn_r_p,
	]
	var bone_local_pos: Array[Vector3] = [
		pelvis_pos,
		Vector3.ZERO,
		neck_pos - pelvis_pos,
		sh_l - pelvis_pos,
		el_l - sh_l,
		sh_r - pelvis_pos,
		el_r - sh_r,
		hip_l_p - pelvis_pos,
		kn_l_p - hip_l_p,
		hip_r_p - pelvis_pos,
		kn_r_p - hip_r_p,
	]

	var skin := Skin.new()
	for bi in range(bone_world_pos.size()):
		skin.add_bind(bi, Transform3D(Basis.IDENTITY, -bone_world_pos[bi]))

	var entry := {
		"mesh": mesh,
		"skin": skin,
		"bone_local": bone_local_pos,
		"pelvis_y": pelvis_pos.y,
		"neck_y": neck_pos.y,
		"hand_l_local": ha_l - el_l,
		"hand_r_local": ha_r - el_r,
		"fig_size": Vector2(fig_w, fig_h),
		"hair_col": hair_col,
		"garment_col": garment_col,
		"crown_uv": crown_uv,
		"skirt": skirt,
	}
	rig_cache[key] = entry
	return entry

func set_playfield_readability(value:float):
	if is_equal_approx(value,playfield_readability):return
	playfield_readability=value
	for mat in materials:mat.set_shader_parameter("playfield_readability",value)

func setup(art: Texture2D, height: float, theme: int, variant: int, actor_id: int):
	texture = art
	joints = JOINTS[theme * 2 + variant]
	seed_offset = fmod(float(actor_id) * 1.618, TAU)
	phase = seed_offset

	var data: Dictionary = _get_or_build_rig(art, height, theme, variant)
	figure_size = data.fig_size
	pelvis_base_y = data.pelvis_y
	neck_base_y = data.neck_y
	has_skirt = data.skirt

	var tint: Color = Color("#dce7fb") if theme in [5, 6] else Color("#f7ebde")
	var v_accent: Color = ShiftState.VENUES[clampi(theme, 0, ShiftState.VENUES.size() - 1)].accent
	var v_light: Color = ShiftState.VENUES[clampi(theme, 0, ShiftState.VENUES.size() - 1)].light
	var rim: Color = v_accent.lerp(v_light, 0.45)

	materials.clear()
	playfield_readability=-1.
	mesh_nodes.clear()
	for _slot in range(3):
		var mat := ShaderMaterial.new()
		mat.shader = MOTION
		mat.set_shader_parameter("artwork", texture)
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("rim_color", Vector3(rim.r, rim.g, rim.b))
		mat.set_shader_parameter("hair_color", Vector3(data.hair_col.r, data.hair_col.g, data.hair_col.b))
		mat.set_shader_parameter("garment_color", Vector3(data.garment_col.r, data.garment_col.g, data.garment_col.b))
		mat.set_shader_parameter("crown_uv", data.crown_uv)
		mat.set_shader_parameter("roughness_val", 0.68)
		mat.set_shader_parameter("metallic_val", 0.14 if theme in [5, 6] else 0.05)
		materials.append(mat)

	var bl: Array = data.bone_local

	# 1. BodyRoot -> Skeleton3D (single seamless skinned mesh) + FK Node3D trackers
	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	skeleton = Skeleton3D.new()
	skeleton.name = "Skeleton"
	body_root.add_child(skeleton)
	for bi in range(BONE_NAMES.size()):
		skeleton.add_bone(BONE_NAMES[bi])
		if BONE_PARENTS[bi] >= 0:
			skeleton.set_bone_parent(bi, BONE_PARENTS[bi])
		skeleton.set_bone_rest(bi, Transform3D(Basis.IDENTITY, bl[bi]))
		skeleton.reset_bone_pose(bi)

	var mi := MeshInstance3D.new()
	mi.name = "PatronSkinnedBody"
	mi.mesh = data.mesh
	mi.skin = data.skin
	mi.skeleton = NodePath("..")
	mi.material_override = materials[0]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	skeleton.add_child(mi)
	mesh_nodes.append(mi)

	# Lightweight FK hierarchy for exact hand_position() both in-tree and headless
	pelvis = Node3D.new(); pelvis.name = "Pelvis"; pelvis.position = bl[B_PELVIS]
	body_root.add_child(pelvis)
	torso = Node3D.new(); torso.name = "Torso"
	pelvis.add_child(torso)
	shoulder_l = Node3D.new(); shoulder_l.name = "ShoulderL"; shoulder_l.position = bl[B_UPPER_L]
	torso.add_child(shoulder_l)
	elbow_l = Node3D.new(); elbow_l.name = "ElbowL"; elbow_l.position = bl[B_FORE_L]
	shoulder_l.add_child(elbow_l)
	hand_socket_l = Node3D.new(); hand_socket_l.name = "HandSocketL"; hand_socket_l.position = data.hand_l_local
	elbow_l.add_child(hand_socket_l)

	shoulder_r = Node3D.new(); shoulder_r.name = "ShoulderR"; shoulder_r.position = bl[B_UPPER_R]
	torso.add_child(shoulder_r)
	elbow_r = Node3D.new(); elbow_r.name = "ElbowR"; elbow_r.position = bl[B_FORE_R]
	shoulder_r.add_child(elbow_r)
	hand_socket_r = Node3D.new(); hand_socket_r.name = "HandSocketR"; hand_socket_r.position = data.hand_r_local
	elbow_r.add_child(hand_socket_r)

	# 2. HeadRoot (child #2 preserved for CI compatibility)
	head_root = Node3D.new()
	head_root.name = "HeadRoot"
	head_root.position = Vector3(0.0, neck_base_y, 0.0)
	add_child(head_root)

	# 3. LegsRoot (child #3 preserved for CI compatibility)
	legs_root = Node3D.new()
	legs_root.name = "LegsRoot"
	add_child(legs_root)
	hip_l = Node3D.new(); hip_l.name = "HipL"; hip_l.position = bl[B_THIGH_L]
	legs_root.add_child(hip_l)
	knee_l = Node3D.new(); knee_l.name = "KneeL"; knee_l.position = bl[B_SHIN_L]
	hip_l.add_child(knee_l)
	hip_r = Node3D.new(); hip_r.name = "HipR"; hip_r.position = bl[B_THIGH_R]
	legs_root.add_child(hip_r)
	knee_r = Node3D.new(); knee_r.name = "KneeR"; knee_r.position = bl[B_SHIN_R]
	hip_r.add_child(knee_r)

	apply_pose()

func set_shadow_casting(enabled: bool):
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for mi in mesh_nodes:
		if is_instance_valid(mi):
			mi.cast_shadow = mode

func animate(dt: float, moving: bool, patience: float = 1.0, action: String = "", progress: float = 0.0, pace: float = 1.0):
	elapsed += dt
	phase = fmod(phase + dt * TAU * 1.8 * clampf(pace, 0.35, 2.15), TAU)
	var blend: float = 1.0 - exp(-dt * 12.5) if dt > 0.0 else 1.0
	walk = lerpf(walk, 1.0 if moving else 0.0, blend)
	var g: float = sin(phase)
	var g_cos: float = cos(phase)
	var skirt_damp: float = 0.52 if has_skirt else 1.0

	var next_left := Vector3(-g * 0.30 * walk - 0.02, -0.08 - maxf(0.0, -g) * 0.22 * walk, -0.02)
	var next_right := Vector3(g * 0.30 * walk - 0.02, -0.08 - maxf(0.0, g) * 0.22 * walk, 0.02)
	var el_lz_target: float = 0.02
	var el_rz_target: float = -0.02
	var next_sway: float = g_cos * 0.022 * walk + sin(elapsed * 1.4 + seed_offset) * 0.012 * (1.0 - walk)
	var next_breath: float = absf(g) * 0.036 * walk + 0.006 * sin(elapsed * 2.1 + seed_offset) * (1.0 - walk)
	var next_head: float = sin(elapsed * 1.15 + seed_offset) * 0.06 * (1.0 - walk)
	var next_nod: float = sin(elapsed * 1.7 + seed_offset) * 0.026

	var torso_pitch: float = 0.022 * walk
	var torso_yaw: float = -g * 0.09 * walk
	var torso_roll: float = g_cos * 0.024 * walk
	var head_yaw: float = sin(elapsed * 1.15 + seed_offset) * 0.11 * (1.0 - walk)

	var hip_lx: float = g * 0.38 * walk * skirt_damp
	var knee_lx: float = maxf(0.0, -g_cos) * 0.48 * walk * skirt_damp
	var hip_rx: float = -g * 0.38 * walk * skirt_damp
	var knee_rx: float = maxf(0.0, g_cos) * 0.48 * walk * skirt_damp

	pose_target = "walk" if moving else "idle"

	if not moving and patience < 0.48 and action == "":
		var wave: float = pow(maxf(0.0, sin(elapsed * 2.8 + seed_offset)), 1.6) * (1.0 - patience / 0.60)
		var tap: float = maxf(0.0, sin(elapsed * 8.2))
		next_right = Vector3(-0.22 - 0.14 * wave, -0.74 - 0.24 * wave, 0.48 + 0.16 * wave)
		el_rz_target = 0.08 + 0.14 * wave
		next_left = Vector3(-0.05, -0.22, -0.18)
		el_lz_target = 0.32
		torso_pitch = 0.045
		next_head = -0.07 * wave
		hip_rx = -0.05 * tap
		knee_rx = 0.12 * tap
		pose_target = "impatient"

	match action:
		"wrong", "miss":
			var react: float = sin(PI * clampf(progress, 0.0, 1.0))
			next_left = Vector3(-0.20 * react, -0.52 * react, -0.40 * react)
			el_lz_target = 0.12 * react
			next_right = Vector3(-0.28 * react, 1.12 * react, 0.56 * react)
			el_rz_target = -0.32 * react
			head_yaw = sin(progress * TAU * 2.5) * 0.32 * react
			next_head = sin(progress * TAU * 2.0) * 0.09 * react
			torso_pitch = -0.10 * react
			next_sway -= 0.025 * react
			pose_target = "frustrated"
		"serve":
			var lift: float = smoothstep(0.03, 0.56, progress) * (1.0 - smoothstep(0.94, 1.25, progress))
			var receive: float = smoothstep(0.0, 0.28, progress)
			var carry: float = smoothstep(1.05, 1.26, progress)
			next_right = Vector3(-0.74 * lift - 0.32 * receive * (1.0 - lift) - 0.26 * carry, -2.18 * lift - 0.82 * carry, 0.28 * lift + 0.22 * receive * (1.0 - lift) + 0.16 * carry)
			el_rz_target = -0.40 * lift - 0.22 * receive * (1.0 - lift) - 0.18 * carry
			next_left = Vector3(-0.06, -0.18, -0.06)
			torso_pitch = 0.05 * receive * (1.0 - lift) - 0.04 * lift + 0.03 * carry
			next_nod = -0.18 * lift + 0.08 * carry
			next_head = -0.04 * lift
			pose_target = "sip" if progress >= 0.52 and progress < 1.05 else "receive"

	left_pose = left_pose.lerp(next_left, blend)
	right_pose = right_pose.lerp(next_right, blend)
	sway = lerpf(sway, next_sway, blend)
	breath = lerpf(breath, next_breath, blend)
	head_tilt = lerpf(head_tilt, next_head, blend)
	head_nod = lerpf(head_nod, next_nod, blend)
	mood = pose_target

	pelvis.position = Vector3(sway, pelvis_base_y + breath, 0.0)
	torso.rotation = torso.rotation.lerp(Vector3(torso_pitch, torso_yaw, torso_roll), blend)
	shoulder_l.rotation = Vector3(left_pose.x, 0.0, left_pose.z)
	elbow_l.rotation = elbow_l.rotation.lerp(Vector3(clampf(left_pose.y, -1.65, 0.0), 0.0, el_lz_target), blend)

	var right_elbow_flex: float = -clampf(absf(right_pose.y) * 0.78, 0.0, 1.68)
	shoulder_r.rotation = Vector3(right_pose.x, 0.0, right_pose.z)
	elbow_r.rotation = elbow_r.rotation.lerp(Vector3(right_elbow_flex, 0.0, el_rz_target), blend)

	var neck_world: Vector3 = pelvis.transform * torso.transform * Vector3(0.0, neck_base_y - pelvis_base_y, 0.0)
	head_root.position = neck_world
	head_root.rotation = head_root.rotation.lerp(Vector3(head_nod, head_yaw, head_tilt), blend)

	hip_l.rotation.x = lerpf(hip_l.rotation.x, hip_lx, blend)
	knee_l.rotation.x = lerpf(knee_l.rotation.x, knee_lx, blend)
	hip_r.rotation.x = lerpf(hip_r.rotation.x, hip_rx, blend)
	knee_r.rotation.x = lerpf(knee_r.rotation.x, knee_rx, blend)

	apply_pose()

func apply_pose():
	if pelvis == null or skeleton == null:
		return
	skeleton.set_bone_pose_position(B_PELVIS, pelvis.position)
	skeleton.set_bone_pose_rotation(B_TORSO, Quaternion.from_euler(torso.rotation))
	skeleton.set_bone_pose_rotation(B_HEAD, Quaternion.from_euler(head_root.rotation))
	skeleton.set_bone_pose_rotation(B_UPPER_L, Quaternion.from_euler(shoulder_l.rotation))
	skeleton.set_bone_pose_rotation(B_FORE_L, Quaternion.from_euler(elbow_l.rotation))
	skeleton.set_bone_pose_rotation(B_UPPER_R, Quaternion.from_euler(shoulder_r.rotation))
	skeleton.set_bone_pose_rotation(B_FORE_R, Quaternion.from_euler(elbow_r.rotation))
	skeleton.set_bone_pose_rotation(B_THIGH_L, Quaternion.from_euler(hip_l.rotation))
	skeleton.set_bone_pose_rotation(B_SHIN_L, Quaternion.from_euler(knee_l.rotation))
	skeleton.set_bone_pose_rotation(B_THIGH_R, Quaternion.from_euler(hip_r.rotation))
	skeleton.set_bone_pose_rotation(B_SHIN_R, Quaternion.from_euler(knee_r.rotation))

# Exact 3D forward-kinematics hand socket position in PatronRig local space.
# Works identically both inside and outside the SceneTree (safe for headless unit tests).
func hand_position(side: int = 1) -> Vector3:
	if pelvis == null:
		return Vector3(0.28 * float(side), figure_size.y * 0.45, 0.12)
	var sh: Node3D = shoulder_r if side > 0 else shoulder_l
	var el: Node3D = elbow_r if side > 0 else elbow_l
	var sock: Node3D = hand_socket_r if side > 0 else hand_socket_l
	var xform: Transform3D = pelvis.transform * torso.transform * sh.transform * el.transform
	return xform * sock.position

