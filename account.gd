class_name Account
extends Node

# Signing in through Planatee, and sending results to its leaderboards. There is
# one of these for the whole visit, outside the scene, so a result still sends
# while the game goes back to the menu.
signal changed

static var instance: Account

var token := ""
var username := ""
var run := ""  # the server's ticket for the game being played


static func of(tree: SceneTree) -> Account:
	if not instance:
		instance = Account.new()
		tree.root.add_child.call_deferred(instance)
	return instance


func _ready() -> void:
	if not OS.has_feature("web"):
		return
	# Coming back from signing in, the token is after the # in the address. Keep
	# it in this browser and tidy the address.
	token = str(JavaScriptBridge.eval("""(function () {
		try {
			var found = location.hash.match(/^#token=(plg_[A-Za-z0-9_-]+)$/);
			if (found) {
				localStorage.setItem('dino_token', found[1]);
				history.replaceState(null, '', location.pathname + location.search);
			}
			return localStorage.getItem('dino_token') || '';
		} catch (e) {
			return '';
		}
	})()""", true))
	if not token.is_empty():
		var reply := await call_server(HTTPClient.METHOD_GET, "/api/game/me")
		if reply.code == 200:
			username = str(reply.body.get("username", ""))
			changed.emit()
		elif reply.code == 401:
			_forget()


func sign_in() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("location.href = %s" % JSON.stringify(Net.SERVER + "/game/connect"), true)


# The browser's own text box works with a phone's keyboard. The name is the
# Planatee username, so it changes there too.
func rename() -> void:
	var typed = JavaScriptBridge.eval("prompt('Your name on the scoreboards (up to 40 characters)', %s)"
			% JSON.stringify(username), true)
	if typed == null or str(typed).strip_edges().is_empty() or str(typed) == username:
		return
	var reply := await call_server(HTTPClient.METHOD_PUT, "/api/game/me", {"username": str(typed)})
	if reply.code == 200:
		username = str(reply.body.get("username", ""))
		changed.emit()
	elif reply.code == 401:
		_forget()
	else:
		JavaScriptBridge.eval("alert('Could not change your name. Keep it to 40 characters.')", true)


func sign_out() -> void:
	call_server(HTTPClient.METHOD_DELETE, "/api/game/me")
	_forget()


# Call as each game starts. A solo or co-op score is only taken with this
# ticket, and only if there has been time to earn it.
func start_run() -> void:
	run = ""
	if token.is_empty():
		return
	var reply := await call_server(HTTPClient.METHOD_POST, "/api/game/runs", {"game": "dino"})
	if reply.code == 201:
		run = str(reply.body.get("run", ""))


# Sends a finished game. Does nothing when signed out.
func report(result: Dictionary) -> void:
	if token.is_empty() or result.is_empty():
		return
	if result.mode != "VERSUS":
		if run.is_empty():
			return
		result.run = run
		run = ""
	var reply := await call_server(HTTPClient.METHOD_POST, "/api/game/scores", result)
	if reply.code == 401:
		_forget()


# {code, body}; a code of 0 means the server wasn't reached.
func call_server(method: int, path: String, body := {}) -> Dictionary:
	var headers := PackedStringArray(["Content-Type: application/json"])
	if not token.is_empty():
		headers.append("Authorization: Bearer " + token)
	var request := HTTPRequest.new()
	request.timeout = 90.0  # the server may need a minute to wake
	add_child(request)
	var text := "" if body.is_empty() else JSON.stringify(body)
	var answer := {"code": 0, "body": {}}
	if request.request(Net.SERVER + path, headers, method, text) == OK:
		var result: Array = await request.request_completed
		answer.code = result[1]
		var reply: String = result[3].get_string_from_utf8()
		var parsed = JSON.parse_string(reply) if not reply.is_empty() else null
		if parsed is Dictionary:
			answer.body = parsed
	request.queue_free()
	return answer


func _forget() -> void:
	token = ""
	username = ""
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.removeItem('dino_token') } catch (e) {}", true)
	changed.emit()
