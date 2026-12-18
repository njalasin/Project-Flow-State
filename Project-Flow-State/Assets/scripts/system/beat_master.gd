##
##	BeatMaster
##	Picks a random song, reads its BPM from the file name (e.g. "space_130bpm.ogg"),
##	and emits a `beat` signal in sync with the audio.
##

class_name BeatMaster extends Node

signal beat(beat_number: int)

const AUDIO_EXTENSIONS := ["ogg", "mp3", "wav"]
const DRIFT_THRESHOLD := 0.01  # seconds

@export_dir var songFolder := "res://Assets/sounds/music/songs"
@export var defaultBpm := 120.0  # Used if a file name has no "###bpm" in it
@export var beatWindow: float
@export var debug := false

@onready var audioPlayer: AudioStreamPlayer = $AudioStreamPlayer
@onready var debug_label: Label = $CanvasLayer/DebugLabel

var bpm := 120.0
var secondsPerBeat := 0.5
var beatCount := 0
var songStartUsec := 0
var started := false
var audioSource: AudioStream
var songPaths: Array[String] = []


func _ready() -> void:
	_scan_songs()
	pick_random_song()

func _scan_songs() -> void:
	songPaths.clear()
	for file_name in DirAccess.get_files_at(songFolder):
		# Exported builds list "song.ogg.import" / ".remap"; strip to get the real path
		var clean := file_name.trim_suffix(".remap").trim_suffix(".import")
		var path := songFolder.path_join(clean)
		if clean.get_extension().to_lower() in AUDIO_EXTENSIONS and path not in songPaths:
			songPaths.append(path)

	if songPaths.is_empty():
		push_warning("BeatMaster: no audio files found in %s" % songFolder)

func _get_bpm_for(file_name: String) -> float:
	var regex := RegEx.create_from_string("(\\d+(?:\\.\\d+)?)bpm")
	var m := regex.search(file_name.to_lower())
	if m:
		return m.get_string(1).to_float()
	push_warning("BeatMaster: no BPM in '%s', using default" % file_name)
	return defaultBpm

func pick_random_song() -> void:
	if songPaths.is_empty():
		return

	var path: String = songPaths.pick_random()
	audioSource = load(path)
	bpm = _get_bpm_for(path.get_file())
	secondsPerBeat = 60.0 / bpm
	beatCount = 0
	started = false

	if debug:
		print("BeatMaster: selected %s @ %.1f BPM" % [path.get_file(), bpm])

# Called by the start-delay Timer so gameplay can begin before the audio does
func _on_start_buffer_timeout() -> void:
	audioPlayer.stream = audioSource
	audioPlayer.play()
	# Account for output latency so our clock matches what's actually audible
	songStartUsec = Time.get_ticks_usec() - int(AudioServer.get_output_latency() * 1_000_000.0)
	started = true

func get_song_time() -> float:
	return (Time.get_ticks_usec() - songStartUsec) / 1_000_000.0

func _process(_delta: float) -> void:
	if not started:
		return

	var songTime := get_song_time()

	# Latency-compensated playback position, used to correct clock drift
	var playbackTime := audioPlayer.get_playback_position() \
		+ AudioServer.get_time_since_last_mix() \
		- AudioServer.get_output_latency()
	var drift := playbackTime - songTime
	if absf(drift) > DRIFT_THRESHOLD:
		songStartUsec -= int(drift * 1_000_000.0)

	# Emit every beat we've reached (catches any missed during a frame hitch)
	var targetBeat := int(songTime / secondsPerBeat)
	while beatCount <= targetBeat:
		beatCount += 1
		beat.emit(beatCount)

	if debug and debug_label:
		debug_label.text = "Beat: %d | Target: %d | Drift: %.4f | Song: %.3f | Playback: %.3f | BPM: %.1f" % [
			beatCount, targetBeat, drift, songTime, playbackTime, bpm]

func is_on_beat() -> bool:
	if not started:
		return false
	var into_beat := fmod(get_song_time(), secondsPerBeat)
	return minf(into_beat, secondsPerBeat - into_beat) <= beatWindow
