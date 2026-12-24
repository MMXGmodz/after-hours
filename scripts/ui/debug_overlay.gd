class_name DebugOverlay
extends PanelContainer
## F3: FPS, position, time, money, deals, recent log lines. F6 +1h, F7 +$100 while open.

var lbl: Label
var player: Player

func build(p: Player) -> void:
	player = p
	theme = UIKit.theme()
	position = Vector2(16, 200)
	lbl = UIKit.label(self, "", 13)
	lbl.custom_minimum_size.x = 520
	visible = Game.debug_enabled

func _process(_d: float) -> void:
	if not visible or Game.session == null:
		return
	var s := Game.session
	var lines: Array = []
	lines.append("FPS %d  draw %d  nodes %d" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), get_tree().get_node_count()])
	lines.append("pos %s" % str(player.global_position.snapped(Vector3(0.1, 0.1, 0.1))))
	lines.append("t=%d day=%d %s seed=%d" % [s.clock.total_minutes, s.clock.day(), s.clock.time_string(), s.seed_value])
	lines.append("cash=%d earned=%d xp=%d rank=%d debt=%d quest=%d" % [s.wallet.cash, s.wallet.total_earned, s.xp, s.rank, s.debt, int(s.quests["main"])])
	for cid in s.customers:
		var c: CustomerState = s.customers[cid]
		lines.append("%s unlocked=%s trust=%.2f next=%d" % [cid, c.unlocked, c.trust, c.next_request_at - s.clock.total_minutes])
	for uid in s.stations:
		var st: Station = s.stations[uid]
		lines.append("%s %s busy=%s rem=%s err=%s" % [uid, st.type_id, st.is_busy(), str(st.job.get("remaining", "-")), st.last_error])
	lines.append("--- F6 +1h | F7 +$100")
	lines.append_array(GameLog.lines.slice(maxi(0, GameLog.lines.size() - 6)))
	lbl.text = "\n".join(lines)
