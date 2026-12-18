extends Node
class_name GithubSignaling

## Сигналинг через GitHub Issues. Репо должно быть публичным.
## Токен: classic PAT со scope "public_repo" или fine-grained с Issues read/write.

const API_BASE := "https://api.github.com"

@export var repo_owner: String = "romangolgssy-sys"
@export var repo_name: String = "lastbell-rooms"
var token: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func setup(owner_name: String, repository: String, pat: String) -> void:
	repo_owner = owner_name
	repo_name = repository
	token = pat

func _headers() -> PackedStringArray:
	return PackedStringArray([
		"Authorization: Bearer " + token,
		"Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2022-11-28",
		"Content-Type: application/json"
	])

func _request(method: int, url: String, body: String = "") -> Dictionary:
	var http := HTTPRequest.new()
	add_child(http)
	http.timeout = 15.0
	var err := http.request(url, _headers(), method, body)
	if err != OK:
		http.queue_free()
		return {"ok": false, "code": -1, "data": null}
	var res: Array = await http.request_completed
	http.queue_free()
	var result_code: int = res[0]
	var response_code: int = res[1]
	var body_bytes: PackedByteArray = res[3]
	var text := body_bytes.get_string_from_utf8()
	var parsed = null
	if text != "":
		parsed = JSON.parse_string(text)
	return {"ok": result_code == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 300, "code": response_code, "data": parsed, "raw": text}

func create_room_issue(code: String) -> int:
	var url := "%s/repos/%s/%s/issues" % [API_BASE, repo_owner, repo_name]
	var body := JSON.stringify({
		"title": "LBROOM:" + code,
		"body": JSON.stringify({"type": "room", "code": code, "created": Time.get_unix_time_from_system()})
	})
	var r := await _request(HTTPClient.METHOD_POST, url, body)
	if not r.ok:
		return -1
	var data = r.data
	if typeof(data) == TYPE_DICTIONARY and data.has("number"):
		return int(data.number)
	return -1

func find_issue_by_code(code: String) -> int:
	var q := URL.encode("repo:%s/%s in:title LBROOM:%s" % [repo_owner, repo_name, code])
	var url := "%s/search/issues?q=%s" % [API_BASE, q]
	var r := await _request(HTTPClient.METHOD_GET, url)
	if not r.ok:
		return -1
	var data = r.data
	if typeof(data) != TYPE_DICTIONARY:
		return -1
	var items = data.get("items", [])
	if typeof(items) != TYPE_ARRAY:
		return -1
	for it in items:
		if typeof(it) == TYPE_DICTIONARY and int(it.get("number", 0)) > 0:
			return int(it.get("number"))
	return -1

func post_comment(issue_number: int, packet: Dictionary) -> bool:
	var url := "%s/repos/%s/%s/issues/%d/comments" % [API_BASE, repo_owner, repo_name, issue_number]
	var body := JSON.stringify({"body": JSON.stringify(packet)})
	var r := await _request(HTTPClient.METHOD_POST, url, body)
	return r.ok

func get_comments(issue_number: int) -> Array:
	var url := "%s/repos/%s/%s/issues/%d/comments?per_page=100" % [API_BASE, repo_owner, repo_name, issue_number]
	var r := await _request(HTTPClient.METHOD_GET, url)
	var out: Array = []
	if not r.ok:
		return out
	var data = r.data
	if typeof(data) != TYPE_ARRAY:
		return out
	for c in data:
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var body_text := String(c.get("body", ""))
		var parsed = JSON.parse_string(body_text)
		if typeof(parsed) == TYPE_DICTIONARY:
			out.append({"id": int(c.get("id", 0)), "packet": parsed})
	return out
