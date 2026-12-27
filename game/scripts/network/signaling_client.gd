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
	if method == HTTPClient.METHOD_POST:
		headers.append("Content-Type: application/json")
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var err := request.request(endpoint + path, headers, method, JSON.stringify(body) if method == HTTPClient.METHOD_POST else "")
	if err != OK:
		request.queue_free()
		return {"status": 0, "data": {}}
	var response: Array = await request.request_completed
	request.queue_free()
	if response[0] != HTTPRequest.RESULT_SUCCESS:
		return {"status": 0, "data": {}}
	var payload: PackedByteArray = response[3]
	var parsed: Variant = JSON.parse_string(payload.get_string_from_utf8())
	return {"status": response[1], "data": parsed if parsed is Dictionary else {}}
