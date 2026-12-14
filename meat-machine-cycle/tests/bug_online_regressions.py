from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_uploader_exists_and_has_public_api() -> None:
    text = read("scripts/core/bug_uploader.gd")
    assert "func enqueue(payload: Dictionary, screenshot_png: PackedByteArray) -> void:" in text
    assert "signal upload_finished(ok: bool)" in text
    assert 'const QUEUE_PATH := "user://bug_queue.jsonl"' in text


def test_uploader_reads_config_and_endpoints() -> None:
    text = read("scripts/core/bug_uploader.gd")
    assert 'ConfigFile' in text and 'bug_backend.cfg' in text
    assert "/rest/v1/bugs" in text
    assert "/storage/v1/object/" in text
    assert "/storage/v1/object/public/" in text
    assert '"apikey"' in text


def test_uploader_serial_and_drains_on_ready() -> None:
    text = read("scripts/core/bug_uploader.gd")
    assert "await" in text and "request_completed" in text
    assert "func _ready() -> void:" in text
    assert "_drain_queue()" in text
    assert "Marshalls.raw_to_base64" in text
    assert "Marshalls.base64_to_raw" in text


def test_reporter_builds_payload_and_enqueues() -> None:
    text = read("scripts/core/bug_reporter.gd")
    assert "func _build_payload(" in text
    assert "uploader.enqueue(" in text
    assert 'get_node_or_null("/root/BugUploader")' in text
    # tester_name wird durchgereicht
    assert "tester_name" in text
    # Screenshot-Bytes für Upload
    assert "save_png_to_buffer()" in text


def test_options_has_tester_name_and_async_toast() -> None:
    text = read("options/MMCOptions.gd")
    assert "_bug_tester_name_edit" in text
    assert "OPT_BUG_TESTER_NAME" in text
    assert "_bug_tester_name_edit.text" in text
    assert "upload_finished" in text


def test_loc_has_new_keys() -> None:
    text = read("scripts/core/loc.gd")
    for key in ["OPT_BUG_TESTER_NAME", "OPT_BUG_SENDING", "OPT_BUG_SENT", "OPT_BUG_QUEUED"]:
        assert key in text, key


def test_uploader_screenshot_best_effort_single_insert() -> None:
    text = read("scripts/core/bug_uploader.gd")
    # Insert-only-RLS: kein return=representation (bräuchte SELECT), kein PATCH (bräuchte UPDATE).
    assert "func _insert_row(payload: Dictionary) -> bool:" in text
    assert "Prefer: return=minimal" in text
    assert "_patch_screenshot" not in text
    assert "return=representation" not in text
    # Screenshot wird vor dem Insert hochgeladen und (wenn vorhanden) in den einen INSERT gepackt.
    assert 'payload["screenshot_url"] = shot_url' in text
    # Screenshot-Fehler darf den Report NICHT mehr abbrechen/queuen — best-effort.
    assert "best-effort" in text


def test_uploader_coerces_int_fields_after_queue_roundtrip() -> None:
    # JSON.parse_string parst alle Zahlen als Float → gequeuete int-Felder werden
    # "8.0" und von Postgres-int-Spalten abgelehnt. Vor dem Insert zurück-casten.
    text = read("scripts/core/bug_uploader.gd")
    assert "INT_FIELDS" in text
    for field in ["arena_index", "xp_level", "xp_current", "scrap"]:
        assert field in text, field


def test_bug_backend_cfg_is_exported() -> None:
    # Root-Cause Build-Bug: bug_backend.cfg ist keine Godot-Resource → mit
    # export_filter=all_resources + leerem include_filter NICHT im PCK → im Build
    # lädt die Config nicht. Muss in include_filter aller Presets stehen.
    text = read("export_presets.cfg")
    # Jeder include_filter muss bug_backend.cfg enthalten (kein leerer mehr).
    for line in text.splitlines():
        if line.strip().startswith("include_filter="):
            assert "bug_backend.cfg" in line, f"include_filter ohne cfg: {line}"
    assert text.count("bug_backend.cfg") >= 3  # Win/Linux/macOS


def test_uploader_disabled_does_not_hang_ui() -> None:
    up = read("scripts/core/bug_uploader.gd")
    # Öffentlicher Enabled-Getter + Request-Timeout gegen Endlos-Hänger.
    assert "func is_enabled() -> bool:" in up
    assert "_http.timeout" in up
    opt = read("options/MMCOptions.gd")
    # UI zeigt "sende…" nur wenn Uploader wirklich aktiv ist, sonst normales "Gespeichert".
    assert "is_enabled()" in opt
