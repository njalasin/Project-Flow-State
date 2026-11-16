##
##	Beat Master Script
##	After a configurable timer's delay, this script uses Digital Signal Processing Time or DSP time
##	for audio scheduling
##

class_name BeatMaster extends Node

@onready var audioPlayer = $AudioStreamPlayer
@onready var debug_label: Label = $CanvasLayer/DebugLabel

@export_dir var songFolder: String = "res://Assets/sounds/music/licensed (do not ship)/"
@export var bpm: float = 120.0   # Fallback BPM if a song isn't listed below
@export var songBpms: Dictionary = {}  # e.g. { "track1.ogg": 128.0, "track2.mp3": 140.0 }
@export var beatWindow: float
@export var debug : bool = false

const AUDIO_EXTENSIONS := ["ogg", "mp3", "wav"]

var audioSource: AudioStream
var songPaths: Array[String] = []
var lastSongPath: String = ""

var secondsPerBeat: float
var beatCount: int = 0
var songStartUsec: int = 0
var started : bool = false

signal beat(beat_number: int)

func _ready() -> void:
	_scan_songs()
	pick_random_song()

func _scan_songs() -> void:
	songPaths.clear()
	var dir := DirAccess.open(songFolder)
	if dir == null:
		push_error("BeatMaster: could not open folder %s" % songFolder)
		return

	for file_name in dir.get_files():
		# In exported builds, imported resources show up as "song.ogg.import"
		# (or ".remap"), so strip those suffixes to get the real resource path.
		var clean_name := file_name.trim_suffix(".remap").trim_suffix(".import")
		if clean_name.get_extension().to_lower() in AUDIO_EXTENSIONS:
			var path := songFolder.path_join(clean_name)
			if not songPaths.has(path):  # Editor lists both the file and its .import
				songPaths.append(path)

	if songPaths.is_empty():
		push_warning("BeatMaster: no audio files found in %s" % songFolder)

func pick_random_song() -> void:
	if songPaths.is_empty():
		return

	var path: String = songPaths.pick_random()
	# Avoid repeating the same song twice in a row when there's a choice
	if songPaths.size() > 1:
		while path == lastSongPath:
			path = songPaths.pick_random()
	lastSongPath = path
	
	audioSource = load(path)

	# Per-song BPM, falling back to the exported default
	bpm = songBpms.get(path.get_file(), bpm)
	secondsPerBeat = 60.0 / bpm

	# Reset beat state for the new song
	beatCount = 0
	started = false

	if debug:
		print("BeatMaster: selected %s @ %.1f BPM" % [path.get_file(), bpm])

func _process(delta): # Called every frame. 'delta' is the elapsed time since the previous frame.
	if !started:
		return

	# Stable, monotonic elapsed time since song start (in seconds)
	var songTimeDSP = (Time.get_ticks_usec() - songStartUsec) / 1_000_000.0

	# Actual playback position, latency-compensated
	# get_playback_position() is only updated once per mix, so we add the
	# small gap since the last mix to interpolate forward, then subtract
	# output latency to estimate what's actually audible right now.
	var playbackTime = audioPlayer.get_playback_position() \
		+ AudioServer.get_time_since_last_mix() \
		- AudioServer.get_output_latency()

	# Fix drifting
	var drift = playbackTime - songTimeDSP # Subtract the tracks elapsed time from the audio player

	if abs(drift) > 0.01: # 10 ms threshold
		# Re-anchor our monotonic clock's start point to absorb the drift
		songStartUsec -= int(drift * 1_000_000.0)

	# Calculate what beat we should be on
	var targetBeat = floor(songTimeDSP / secondsPerBeat)
	# Trigger missed beats safely
	while beatCount <= targetBeat:
		beatCount = beatCount + 1
		beat.emit(beatCount)
		
	if debug:
		if debug_label:
			debug_label.text = "Beat: %d | Target: %.2f | Drift: %.4f | SongDSP: %.3f | Playback: %.3f" % [
				beatCount, targetBeat, drift, songTimeDSP, playbackTime
			]
			debug_label.add_theme_color_override("font_color", Color.RED)
func _on_start_buffer_timeout(): # Timer is used here so it can delay the audio track from beginning before gameplay has begun
	audioPlayer.stream = audioSource
	audioPlayer.play()
	# Capture the monotonic start time. We add output latency (converted to usec)
	# so our clock accounts for the delay before the first sample is actually heard.
	songStartUsec = Time.get_ticks_usec() - int(AudioServer.get_output_latency() * 1_000_000.0)
	started = true

func was_on_beat() -> bool:
	var songTimeDSP = (Time.get_ticks_usec() - songStartUsec) / 1_000_000.0
	# How far are we from the nearest beat?
	var beatInterval = fmod(songTimeDSP, secondsPerBeat)
	var distanceToNearestBeat = min(beatInterval, secondsPerBeat - beatInterval)

	return distanceToNearestBeat <= beatWindow

func get_song_time() -> float:
	return (Time.get_ticks_usec() - songStartUsec) / 1_000_000.0

func is_on_beat() -> bool:
	if !started:
		return false
	var into_beat := fmod(get_song_time(), secondsPerBeat)
	var dist := minf(into_beat, secondsPerBeat - into_beat)
	return dist <= beatWindow
