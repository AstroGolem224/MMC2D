extends RefCounted
## Unit-Test für [R4-CPU-04]: Connect-Watchdog als stoppbarer Timer-Node + monotone
## _join_attempt_id gegen das Stale-Timeout-Race — joint ein Nutzer binnen Timeout zweimal
## (falscher Code → korrekter Code), darf der ALTE Timeout-Callback die zweite Verbindung
## nicht per leave()/connection_failed abschießen. Booten als Szene (run_tests.tscn) —
## nutzt den CoopManager-Autoload, aber kein echtes Netz/Signaling (Callbacks direkt gerufen).

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# Zustand sichern (Autoload wird von anderen Suiten mitgenutzt).
	var s_awaiting: bool = CoopManager._awaiting_internet_connect
	var s_attempt: int = CoopManager._join_attempt_id

	var failed_reasons: Array[String] = []
	var on_failed := func(reason: String) -> void: failed_reasons.append(reason)
	CoopManager.connection_failed.connect(on_failed)

	# --- 1. Arm erzeugt einen laufenden one-shot Timer-Node als Kind des Autoloads ---
	CoopManager._join_attempt_id += 1
	var attempt_1: int = CoopManager._join_attempt_id
	CoopManager._awaiting_internet_connect = true
	CoopManager._arm_internet_connect_timeout()
	var t1: Timer = CoopManager._connect_timeout_timer
	if t1 != null and t1.one_shot and not t1.is_stopped() and t1.get_parent() == CoopManager:
		passed += 1
	else:
		failures.append("arm: erwartet laufenden one-shot Timer als CoopManager-Kind")

	# --- 2. Doppel-Join (Re-Arm mit neuer attempt_id): alter Timer gestoppt + entsorgt ---
	CoopManager._join_attempt_id += 1
	CoopManager._arm_internet_connect_timeout()
	var t2: Timer = CoopManager._connect_timeout_timer
	if t2 != null and t2 != t1:
		passed += 1
	else:
		failures.append("re-arm: erwartet frischen Timer-Node (nicht den alten)")
	if t1 != null and t1.is_stopped() and t1.is_queued_for_deletion():
		passed += 1
	else:
		failures.append("re-arm: alter Timer sollte gestoppt + queue_freed sein")

	# --- 3. Stale-Timeout (attempt_id des ERSTEN Joins) ist ein No-op ---
	CoopManager._on_internet_connect_timeout(attempt_1)
	if CoopManager._awaiting_internet_connect and failed_reasons.is_empty():
		passed += 1
	else:
		failures.append("stale-timeout: alter Callback darf weder awaiting kippen noch connection_failed feuern")

	# --- 4. Aktueller Timeout (awaiting scharf) → leave() + genau ein connection_failed ---
	CoopManager._on_internet_connect_timeout(CoopManager._join_attempt_id)
	if not CoopManager._awaiting_internet_connect and failed_reasons.size() == 1:
		passed += 1
	else:
		failures.append("timeout: erwartet awaiting=false + genau 1x connection_failed, got %d" % failed_reasons.size())
	if CoopManager._connect_timeout_timer == null:
		passed += 1
	else:
		failures.append("timeout: leave() sollte den Watchdog-Timer entsorgen (Referenz null)")

	# --- 5. Timeout nach entschärftem Watchdog (awaiting=false) ist ein No-op ---
	CoopManager._on_internet_connect_timeout(CoopManager._join_attempt_id)
	if failed_reasons.size() == 1:
		passed += 1
	else:
		failures.append("disarmed-timeout: kein weiteres connection_failed erwartet, got %d" % failed_reasons.size())

	# --- 6. Grace-Timer: _stop_signaling_after_grace armiert, _teardown_net stoppt ---
	CoopManager._stop_signaling_after_grace()
	var grace: Timer = CoopManager._signaling_grace_timer
	if grace != null and grace.one_shot and not grace.is_stopped():
		passed += 1
	else:
		failures.append("grace: erwartet laufenden one-shot Grace-Timer")
	CoopManager._teardown_net()
	if CoopManager._signaling_grace_timer == null and grace != null and grace.is_stopped() and grace.is_queued_for_deletion():
		passed += 1
	else:
		failures.append("grace: _teardown_net sollte den Grace-Timer stoppen + entsorgen")

	CoopManager.connection_failed.disconnect(on_failed)
	CoopManager._awaiting_internet_connect = s_awaiting
	CoopManager._join_attempt_id = s_attempt

	return {"passed": passed, "failed": failures.size(), "failures": failures}
