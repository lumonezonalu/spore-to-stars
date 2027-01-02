class_name StageEntity
extends RefCounted

## 四阶段通用动态实体数据结构（营养细胞、微生物、能量水晶、部落野兽、陨石、星碎、虚空战机、虚空无畏舰 Boss）
## to_render_dict() 100% 对齐 WorldEntityRenderer.set_world_state() 绘图字段。

var id: int = 0
var kind: String = ""
var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var rot: float = 0.0
var radius: float = 14.0
var hp: float = 20.0
var max_hp: float = 20.0
var value: float = 0.0
var score_value: int = 0
var heal_value: float = 0.0
var contact_dmg: float = 0.0
var speed: float = 0.0

var tier: int = 0
var entity_name: String = ""
var kin_state: String = ""
var quest_id: String = ""
var dangerous: bool = false
var enraged: bool = false

var state: String = "idle"
var state_timer: float = 0.0
var aux_timer: float = 0.0
var summon_timer: float = 0.0
var slow_timer: float = 0.0
var stun_timer: float = 0.0
var blind_timer: float = 0.0
var burn_timer: float = 0.0
var burn_dps: float = 0.0
var telegraph_dir: Vector2 = Vector2.RIGHT
var hit_flash: float = 0.0
var phase2: bool = false
var shield_ratio: float = 0.0
var alive: bool = true


func get_hp_ratio() -> float:
	if max_hp <= 0.0:
		return 1.0
	return clampf(hp / max_hp, 0.0, 1.0)


func apply_damage(amount: float) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	var effective := amount
	if (kind == "void_dreadnought" or kind == "abyssal_leviathan") and shield_ratio > 0.0:
		effective *= (1.0 - clampf(shield_ratio, 0.0, 0.85))
	hp = maxf(0.0, hp - effective)
	hit_flash = 0.16
	if hp <= 0.0:
		alive = false
	return effective


func tick_status(dt: float) -> float:
	if hit_flash > 0.0:
		hit_flash = maxf(0.0, hit_flash - dt * 5.0)
	if slow_timer > 0.0:
		slow_timer = maxf(0.0, slow_timer - dt)
	if stun_timer > 0.0:
		stun_timer = maxf(0.0, stun_timer - dt)
	if blind_timer > 0.0:
		blind_timer = maxf(0.0, blind_timer - dt)
	var burn_dealt := 0.0
	if burn_timer > 0.0 and alive:
		burn_timer = maxf(0.0, burn_timer - dt)
		if burn_dps > 0.0:
			burn_dealt = apply_damage(burn_dps * dt)
	return burn_dealt


func get_effective_speed() -> float:
	if stun_timer > 0.0:
		return 0.0
	if blind_timer > 0.0:
		return speed * 0.45
	if slow_timer > 0.0:
		return speed * 0.55
	return speed


func to_render_dict() -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"pos": pos,
		"rot": rot,
		"radius": radius,
		"hp_ratio": get_hp_ratio(),
		"tier": tier,
		"name": entity_name,
		"kin_state": kin_state,
		"dangerous": dangerous,
		"enraged": enraged,
		"state": state,
		"telegraph_dir": telegraph_dir,
		"hit_flash": hit_flash,
		"phase2": phase2,
		"shield_ratio": shield_ratio,
		"slow_timer": slow_timer,
		"stun_timer": stun_timer,
		"blind_timer": blind_timer,
		"burn_timer": burn_timer,
	}
