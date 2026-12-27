extends SceneTree
## Pretends to be GitHub for tests of the updater, only on this computer.
## Run: godot --headless --path . --script res://tests/update_server.gd -- <port> <zip or apk> <version> <mode> <seconds>
## Modes: good, checksum (wrong one), cut (connection lost), garbage (no JSON)

var _server := TCPServer.new()
var _args := OS.get_cmdline_user_args()


func _initialize() -> void:
	_server.listen(int(_args[0]), "127.0.0.1")
	create_timer(float(_args[4])).timeout.connect(quit)


func _process(_delta: float) -> bool:
	if _server.is_connection_available():
		_answer(_server.take_connection())
	return false


func _answer(peer: StreamPeerTCP) -> void:
	var request := ""
	while not request.contains("\r\n\r\n"):
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			return
		request += peer.get_utf8_string(peer.get_available_bytes()) if peer.get_available_bytes() > 0 else ""
		OS.delay_msec(1)
	print(request.get_slice("\r\n", 0))
	var body := FileAccess.get_file_as_bytes(_args[1])
	if request.begins_with("GET /latest"):
		var digest := "0".repeat(64) if _args[3] == "checksum" else FileAccess.get_sha256(_args[1])
		var text := JSON.stringify({"tag_name": "v" + _args[2], "assets": [{"name": "ArkanoidBabcia-%s.%s" % [_args[2], _args[1].get_extension()], "digest": "sha256:" + digest,
			"browser_download_url": "http://127.0.0.1:%s/new.zip" % _args[0]}]})
		body = ("<html>?" if _args[3] == "garbage" else text).to_utf8_buffer()
	peer.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % body.size()).to_utf8_buffer())
	if _args[3] == "cut" and not request.begins_with("GET /latest"):
		body = body.slice(0, body.size() / 2)
	peer.put_data(body)
	OS.delay_msec(300)
	peer.disconnect_from_host()
