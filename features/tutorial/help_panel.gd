class_name HelpPanel
extends Control

signal close_requested

@export var help_label: Label
@export var close_button: Button

func _ready() -> void:
	close_button.pressed.connect(close)
	hide()
	
func open(text: String) -> void:
	close()
	help_label.text = text
	_on_open()


func close() -> void:
	_on_close()

func _on_open() -> void:
	show()

func _on_close() -> void:
	close_requested.emit()
	hide()
