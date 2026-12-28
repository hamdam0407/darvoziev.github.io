class_name Dialogue
## Разбор сценарных файлов story/*.txt. Формат описан в docs/EDITING.md.
static var _scenes := {}

static func scenes() -> Dictionary:
	if _scenes.is_empty():
		for f in ["ch1", "ch2", "ch3", "ch4", "ch5", "side", "rift"]: _parse(FileAccess.get_file_as_string("res://data/story/%s.txt" % f), f)
	return _scenes

static func _parse(src: String, file: String) -> void:
	var cur: Array = []; var ln := 0
	for raw in src.split("\n"):
		ln += 1; var l := raw.strip_edges()
		if l == "" or l.begins_with("#"): continue
		if l.begins_with("=="):
			cur = []; _scenes[l.trim_prefix("==").strip_edges()] = cur; continue
		if l.begins_with(":"): cur.append({op = "label", name = l.substr(1).strip_edges()}); continue
		if l.begins_with("*"):
			var c := {text = "", cond = "", fx = [], to = "", line = ln}; var t := l.substr(1).strip_edges()
			if t.begins_with("["): c.cond = t.substr(1, t.find("]") - 1); t = t.substr(t.find("]") + 1).strip_edges()
			if t.contains("->"): c.to = t.get_slice("->", 1).strip_edges(); t = t.get_slice("->", 0).strip_edges()
			if t.contains("{"): for e in t.get_slice("{", 1).get_slice("}", 0).split(";"): c.fx.append(e.strip_edges())
			if t.contains("{"): t = t.get_slice("{", 0).strip_edges()
			c.text = t
			if cur.is_empty() or cur[-1].op != "choice": cur.append({op = "choice", list = []})
			cur[-1].list.append(c); continue
		if l.begins_with("@"):
			var a := l.substr(1).split(" ", false); cur.append({op = "cmd", args = Array(a), raw = l.substr(1), file = file, line = ln}); continue
		var i := l.find(":")
		if i > 0:
			var who := l.substr(0, i).strip_edges(); var emo := ""
			if who.contains("("): emo = who.get_slice("(", 1).get_slice(")", 0); who = who.get_slice("(", 0).strip_edges()
			cur.append({op = "say", who = who, emo = emo, text = l.substr(i + 1).strip_edges(), line = ln}); continue
		push_error("%s.txt:%d: не разобрана строка: %s" % [file, ln, l])
