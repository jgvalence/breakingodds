class_name ScoreBreakdownFormatter
extends RefCounted

static func format_compact(base_chips: int, chip_bonus: int, mult: int, xmult: float = 1.0) -> String:
	return _format_breakdown(base_chips, chip_bonus, mult, xmult, " | ")

static func format_detail(base_chips: int, chip_bonus: int, mult: int, xmult: float = 1.0) -> String:
	return _format_breakdown(base_chips, chip_bonus, mult, xmult, "  ")

static func _format_breakdown(base_chips: int, chip_bonus: int, mult: int, _xmult: float, separator: String) -> String:
	var parts: Array[String] = []
	parts.append(_format_chips(base_chips, chip_bonus))
	parts.append(Localization.textf("ui.score.breakdown.mult", {
		"mult": max(1, mult)
	}, "Mult {mult}"))
	return separator.join(parts)

static func _format_chips(base_chips: int, chip_bonus: int) -> String:
	if chip_bonus == 0:
		return Localization.textf("ui.score.breakdown.chips", {
			"chips": max(0, base_chips)
		}, "{chips} chips")
	var bonus_text: String = "+%d" % chip_bonus if chip_bonus > 0 else str(chip_bonus)
	return Localization.textf("ui.score.breakdown.chips_bonus", {
		"base": max(0, base_chips),
		"bonus": bonus_text
	}, "{base}{bonus} chips")
