class_name PlayResult
extends RefCounted

var ok: bool = false
var reason: String = ""
var events: Array[String] = []


static func success(p_events: Array[String]) -> PlayResult:
	var result: PlayResult = PlayResult.new()
	result.ok = true
	result.events = p_events
	return result


static func fail(p_reason: String) -> PlayResult:
	var result: PlayResult = PlayResult.new()
	result.ok = false
	result.reason = p_reason
	return result
