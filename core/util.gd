class_name Util extends RefCounted
static func fmt_duration(sec: float) -> String:
	var s := int(ceil(sec))
	if s < 60:
		return "%d ث" % s
	var m := s / 60
	if m < 60:
		return "%d د" % m
	var h := m / 60
	return "%d س %d د" % [h, m % 60] if m % 60 > 0 else "%d س" % h
