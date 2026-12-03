## ItemVaultLogger: static-singleton log facade for the plugin. Addon scripts
## route runtime output through `error` / `warn` / `info` instead of Godot's
## `push_error` / `push_warning` so a game can redirect, filter, or suppress it.
##
## Games inject an `ItemVaultLogSink` via `set_log_sink()` at boot. With no sink
## (or after the game releases it), logging routes through Godot's `push_error` /
## `push_warning` / `print`, preserving editor + stderr output.
##
## Static singleton on purpose: plugins avoid wiring a logger into every script,
## and games set the sink once. Call sites stay close to plain `push_warning`
## with no constructor parameters or scene wiring.
##
## Usage:
##   var _sink := MyGameLogSink.new()
##   ItemVaultLogger.set_log_sink(_sink)
##   ItemVaultLogger.error("InventorySave", "version mismatch")
class_name ItemVaultLogger
extends RefCounted

## Plugin-wide log sink, held weakly. The game owns it; when released, logging
## falls back to Godot's push_error/push_warning. No cleanup call required.
static var _log_sink_ref: WeakRef = null

## Inject a game-provided sink (idempotent). Held weakly, so the caller must
## keep a strong owner; pass `null` to fall back to Godot logging.
static func set_log_sink(p_sink: ItemVaultLogSink) -> void:
	if p_sink == null:
		_log_sink_ref = null
		return
	_log_sink_ref = weakref(p_sink)

## Clear the weak reference (test isolation or explicit disable).
static func clear_log_sink() -> void:
	_log_sink_ref = null

## Current sink from the weak reference, or a default fallback.
static func get_log_sink() -> ItemVaultLogSink:
	if _log_sink_ref != null:
		var resolved: ItemVaultLogSink = _log_sink_ref.get_ref()
		if resolved != null:
			return resolved
	return _DefaultLogSink.new()

## Route a plugin error through the current log sink.
static func error(p_source: String, p_message: String) -> void:
	get_log_sink().error(p_source, p_message)

## Route a plugin warning through the current log sink.
static func warn(p_source: String, p_message: String) -> void:
	get_log_sink().warn(p_source, p_message)

## Route a plugin info through the current log sink.
static func info(p_source: String, p_message: String) -> void:
	get_log_sink().info(p_source, p_message)

## Routes to Godot's push_error / push_warning / print when no game sink is injected.
class _DefaultLogSink extends ItemVaultLogSink:
	func error(p_source: String, p_message: String) -> void:
		push_error("[%s] %s" % [p_source, p_message])

	func warn(p_source: String, p_message: String) -> void:
		push_warning("[%s] %s" % [p_source, p_message])

	func info(p_source: String, p_message: String) -> void:
		print("[%s] %s" % [p_source, p_message])
