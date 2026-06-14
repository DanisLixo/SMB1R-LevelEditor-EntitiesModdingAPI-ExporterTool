extends Node

const VERSION_CHECK_URL := "https://cdn.jsdelivr.net/gh/JHDev2006/Super-Mario-Bros.-Remastered-Public@main/version.txt"
const SNAPSHOT_CHECK_URL := "https://cdn.jsdelivr.net/gh/JHDev2006/Super-Mario-Bros.-Remastered-Public@refs/heads/1.1/snapshot_version.txt"

var in_process := false

var server_version := ""
var current_is_snapshot := false

signal found_version
signal found_snapshot

func _ready() -> void:
	get_server_version()

var found_it := false
func get_server_version() -> void:
	if (in_process): return
	
	in_process = true
	
	var http = HTTPRequest.new()
	add_child(http)
	
	var url := SNAPSHOT_CHECK_URL
	http.request(url, [], HTTPClient.METHOD_GET)
	http.request_completed.connect(snapshot_got)
	
	await found_snapshot
	
	http.request_completed.disconnect(snapshot_got)
	
	if (!current_is_snapshot):
		url = VERSION_CHECK_URL
		http.request(url, [], HTTPClient.METHOD_GET)
		http.request_completed.connect(version_got)
	
	in_process = false

func version_got(_result, response_code, _headers, body) -> void:
	if response_code == 200:
		server_version = body.get_string_from_utf8().replace("\n", "")
	else:
		server_version = "-1"
	
	found_version.emit()

func snapshot_got(_result, response_code, _headers, body) -> void:
	if response_code == 200:
		server_version = body.get_string_from_utf8().replace("\n", "")
		current_is_snapshot = true
		found_version.emit()
	
	found_snapshot.emit()

func found_server_version() -> bool:
	return server_version != "" && server_version != "-1"
