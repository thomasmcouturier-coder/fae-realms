class_name GardenClearing
extends PondBank
## F5 owns the v2 slot. F6 on PondBank remains a disposable, file-free garden.

signal audio_cue(event: AudioCueEvent)

const SAVE_INTERVAL := 5.0
const Status := GardenSaveV2.Status

var saves := GardenSaveV2.new()
var load_status: GardenSaveV2.Status
var _is_saving := false
var _save_left := SAVE_INTERVAL
@onready var _dialog: ConfirmationDialog = $NewGardenDialog


func _initial_garden() -> GardenModel:
	guide.enable_chronicle()
	guide.chronicle.new_garden.connect(_dialog.popup_centered)
	_dialog.confirmed.connect(new_garden)
	var loaded := saves.read(ground)
	load_status = loaded.status
	_is_saving = load_status in [Status.MISSING, Status.PRIMARY, Status.BACKUP]
	match load_status:
		Status.MISSING:
			var initial := _fresh()
			if initial != null and not saves.write(initial):
				# The directory may be temporarily unwritable. Keep both retry paths.
				guide.chronicle.notice("Save failed. The garden will try again.")
			return initial
		Status.BACKUP:
			guide.chronicle.notice("Opened the backup. Recent changes may be missing.")
		Status.UNSUPPORTED:
			guide.chronicle.notice("A newer garden is protected. Saving is off.", true)
		Status.INVALID, Status.IO_ERROR:
			guide.chronicle.notice("Could not open your garden. Saving is off.", true)
	if loaded.model == null:
		return _fresh()
	var garden := loaded.model
	if garden.chronicle == null:
		garden.chronicle = GardenChronicle.new()
		garden.chronicle.remember_existing(garden)
	return garden


func _fresh() -> GardenModel:
	var garden := super._initial_garden()
	if garden != null:
		garden.chronicle = GardenChronicle.new()
	return garden


func _sync(snap: bool, from_step := false) -> void:
	super._sync(snap, from_step)
	guide.chronicle.refresh(model.chronicle)
	for moment in model.chronicle.take_moments():
		var root := moment.origin
		if not root.is_finite():
			root = STARTER_SITE
		var target := flora.source_anchor(moment.source_id)
		if not target.is_finite() or target.distance_to(root) < 5.0:
			target = root + Vector2(14, -48)
		_feedback.celebrate(root, target, ChronicleView.tint(moment.key))
		audio_cue.emit(AudioCueEvent.new(moment.key, root))


func _process(delta: float) -> void:
	super._process(delta)
	if not _is_saving or not is_finite(delta) or delta < 0:
		return
	_save_left -= delta
	if _save_left <= 0:
		_save_left = SAVE_INTERVAL + fmod(_save_left, SAVE_INTERVAL)
		if not _save_garden():
			guide.chronicle.notice("Save failed. The garden will try again.")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _is_saving and not _save_garden():
		push_warning("Could not save the garden on close.")


func _save_garden() -> bool:
	return _is_saving and saves.write(model)


## Publish the replacement to disk before retiring any live model, view or plan.
func new_garden() -> bool:
	if not _save_garden():
		guide.chronicle.notice("Could not save this garden. It stays open.", not _is_saving)
		return false
	var fresh := _fresh()
	if fresh == null or not saves.write(fresh):
		guide.chronicle.notice("Could not start a new garden. This one stays open.")
		return false
	model.action_resolved.disconnect(_on_action)
	model.sublimated.disconnect(_on_sublimation)
	flora.clear_garden()
	carpet.clear_garden()
	water.clear_garden()
	_feedback.clear_garden()
	guide.collapsed = false
	_save_left = SAVE_INTERVAL
	_install(fresh)
	guide.chronicle.notice("A new garden begins.")
	return true
