extends Node

var endpoint := ""


func configure(url: String) -> bool:
	endpoint = url.strip_edges().trim_suffix("/")
	return endpoint.begins_with("https://") or endpoint.begins_with("http://127.0.0.1:")


func send(path: String, method: HTTPClient.Method = HTTPClient.METHOD_GET, body: Dictionary = {}, token := "") -> Dictionary:
	var request := HTTPRequest.new()
	request.timeout = 12.0
	request.max_redirects = 0
	request.body_size_limit = 49152
	add_child(request)
	var headers := PackedStringArray(["Accept: application/json"])
	var sends_body := method in [HTTPClient.METHOD_POST, HTTPClient.METHOD_PUT]
	if sends_body:
		headers.append("Content-Type: application/json")
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var err := request.request(endpoint + path, headers, method, JSON.stringify(body) if sends_body else "")
	if err != OK:
		request.queue_free()
		return {"status": 0, "data": {}}
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		return {"status": 0, "data": {}}
	var payload: PackedByteArray = response[3]
	var body_text := payload.get_string_from_utf8().strip_edges()
	var data := {}
	if not body_text.is_empty():
		var json := JSON.new()
		if json.parse(body_text) == OK and json.data is Dictionary:
			data = json.data
	return {"status": response[1], "data": data}
