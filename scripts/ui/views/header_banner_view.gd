class_name HeaderBannerView
extends RefCounted

var _title: Label
var _kicker: Label
var _subtitle: Label

func build(parent: Container) -> void:
	_title = Label.new()
	_title.text = Localization.text("ui.header.title", "Broken Odds")
	DesignSystem.apply_label_variant(_title, "title")
	parent.add_child(_title)

	_kicker = Label.new()
	_kicker.text = Localization.text("ui.header.kicker", "Break the odds. Roll the impossible.")
	DesignSystem.apply_label_variant(_kicker, "kicker")
	parent.add_child(_kicker)

	_subtitle = Label.new()
	_subtitle.text = Localization.text("ui.header.subtitle", "A dark casino score roguelite prototype. Draw five dice from the bag each round, beat the target, then cash out or press deeper into the odds.")
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	DesignSystem.apply_label_variant(_subtitle, "muted")
	parent.add_child(_subtitle)
