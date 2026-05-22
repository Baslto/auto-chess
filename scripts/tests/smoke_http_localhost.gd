# Diagnostik: nackter HTTPRequest gegen localhost:8090, ohne NetworkClient.
extends SceneTree

func _init() -> void:
	print("=== HTTPRequest localhost diagnostic ===")
	for url in ["http://localhost:8090/api/health", "http://127.0.0.1:8090/api/health"]:
		print("\nTrying: " + url)
		var req := HTTPRequest.new()
		root.add_child(req)
		await process_frame
		var done := [false]
		var got_code := [-1]
		var got_body := [""]
		req.request_completed.connect(func(r, code, _h, body):
			got_code[0] = code
			got_body[0] = body.get_string_from_utf8()
			done[0] = true
		)
		var err := req.request(url)
		print("  request err = ", err)
		var i := 0
		while not done[0] and i < 60 * 5:   # 5 sec
			await process_frame
			i += 1
		if not done[0]:
			print("  TIMEOUT")
		else:
			print("  code=%d body=%s" % [got_code[0], got_body[0]])
		req.queue_free()
		await process_frame
	quit(0)
