class_name NPCLocalLLM
extends RefCounted
## Optional plug-in point for an on-device language model. It ONLY rephrases
## NPC lines. It is off by default and the game runs with plain code when no
## model is present. Any local HTTP endpoint that accepts a prompt (for example
## a llama.cpp server, Ollama on localhost, or a phone AI runtime wrapper) can
## be used. Failures, timeouts and disabled settings always return the
## original line.


static func is_enabled(settings: Dictionary) -> bool:
	return bool(settings.get("llm_enabled", false)) and String(settings.get("llm_endpoint", "")).strip_edges() != ""


static func endpoint(settings: Dictionary) -> String:
	return String(settings.get("llm_endpoint", "http://127.0.0.1:8080/completion")).strip_edges()


static func build_prompt(text: String, context: Dictionary) -> String:
	# Short, plain prompt. The model may change the wording, never the facts.
	var who := String(context.get("name", "An NPC"))
	var role := String(context.get("role", "contestant"))
	var mood := String(context.get("mood", "steady"))
	return "You rephrase one line of dialogue for a singing competition game. Keep the same meaning, keep it under 30 words, no new facts, no emoji. Speaker: %s (%s), mood: %s. Line: %s" % [who, role, mood, text]


static func parse_reply(body: String) -> String:
	# Accepts plain text, llama.cpp completion JSON or OpenAI-style JSON.
	var trimmed := body.strip_edges()
	if trimmed.begins_with("{"):
		var parsed: Variant = JSON.parse_string(trimmed)
		if parsed is Dictionary:
			for key in ["content", "response", "text", "line"]:
				if parsed.has(key) and String(parsed[key]).strip_edges() != "":
					return String(parsed[key]).strip_edges().substr(0, 180)
			if parsed.get("choices", null) is Array and not parsed.choices.is_empty():
				var ch: Dictionary = parsed.choices[0]
				if ch.get("message", null) is Dictionary:
					return String(ch.message.get("content", "")).strip_edges().substr(0, 180)
				if ch.has("text"):
					return String(ch.text).strip_edges().substr(0, 180)
	return trimmed.substr(0, 180)


static func rephrase_sync(text: String, settings: Dictionary) -> String:
	# Blocking fallback for tests and headless tools. Returns the input unless
	# the plug-in is enabled and the endpoint answers quickly.
	if not is_enabled(settings):
		return text
	var url := endpoint(settings)
	var http := HTTPClient.new()
	var scheme := 1 if url.begins_with("https://") else 0
	var rest := url.trim_prefix("https://").trim_prefix("http://")
	var slash := rest.find("/")
	var host := rest.substr(0, slash) if slash >= 0 else rest
	var path := rest.substr(slash) if slash >= 0 else "/"
	if http.connect_to_host(host, 443 if scheme == 1 else 80) != OK:
		return text
	var start := Time.get_ticks_msec()
	while http.get_status() == HTTPClient.STATUS_CONNECTING or http.get_status() == HTTPClient.STATUS_RESOLVING:
		http.poll()
		if Time.get_ticks_msec() - start > 350:
			http.close()
			return text
	var payload := JSON.stringify({"prompt": build_prompt(text, {}), "max_tokens": 60})
	if http.request(HTTPClient.METHOD_POST, path, ["Content-Type: application/json"], payload) != OK:
		http.close()
		return text
	while http.get_status() == HTTPClient.STATUS_REQUESTING:
		http.poll()
		if Time.get_ticks_msec() - start > 600:
			http.close()
			return text
	if http.get_status() != HTTPClient.STATUS_BODY and http.get_status() != HTTPClient.STATUS_CONNECTED:
		http.close()
		return text
	var bytes := PackedByteArray()
	while http.get_status() == HTTPClient.STATUS_BODY:
		http.poll()
		var chunk := http.read_response_body_chunk()
		if chunk.size() > 0:
			bytes.append_array(chunk)
		if Time.get_ticks_msec() - start > 900:
			break
	http.close()
	var reply := parse_reply(bytes.get_string_from_utf8())
	if reply == "":
		return text
	return reply


static func rephrase_async(host: Node, text: String, context: Dictionary, settings: Dictionary, cb: Callable) -> void:
	# Non-blocking version for the live game. cb receives the final line.
	if not is_enabled(settings) or host == null or not is_instance_valid(host):
		cb.call(text)
		return
	var req := HTTPRequest.new()
	req.timeout = 1.5
	host.add_child(req)
	var url := endpoint(settings)
	if not url.begins_with("http"):
		url = "http://" + url
	req.request_completed.connect(func(_result: int, _code: int, _headers: PackedStringArray, body: PackedByteArray):
		var out := text
		if body.size() > 0:
			var reply := parse_reply(body.get_string_from_utf8())
			if reply != "":
				out = reply
		if is_instance_valid(req):
			req.queue_free()
		cb.call(out))
	var prompt := build_prompt(text, context)
	var body := ""
	var headers := PackedStringArray(["Content-Type: application/json"])
	if url.contains("v1/chat"):
		body = JSON.stringify({"messages": [{"role": "user", "content": prompt}], "max_tokens": 60})
	else:
		body = JSON.stringify({"prompt": prompt, "n_predict": 60, "stream": false})
	if req.request(url, headers, HTTPClient.METHOD_POST, body) != OK:
		if is_instance_valid(req):
			req.queue_free()
		cb.call(text)
