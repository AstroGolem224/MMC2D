from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def test_fetcher_exists_and_editor_guarded() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "func is_enabled() -> bool:" in text
    assert "func fetch_bugs() -> Array:" in text
    assert "func set_status(id: String, status: String) -> bool:" in text
    assert 'OS.has_feature("editor")' in text
    assert "SUPABASE_SERVICE_KEY" in text
    assert "SUPABASE_URL" in text
    assert 'const ENV_PATH := "res://tools/.env"' in text


def test_fetcher_endpoints_and_serial() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "/rest/v1/bugs" in text
    assert "HTTPClient.METHOD_GET" in text
    assert "HTTPClient.METHOD_PATCH" in text
    assert "await" in text and "request_completed" in text
    assert "id=eq." in text


def test_fetcher_sync_to_markdown() -> None:
    text = read("scripts/core/bug_fetcher.gd")
    assert "func sync_to_markdown(bugs: Array) -> int:" in text
    assert "func _build_remote_block(" in text
    assert "<!-- remote:" in text
    assert "BugReporter._path_for_reports()" in text
    assert "BugReporter._append_to_file(" in text
    assert "BugReporter._count_existing_bugs()" in text
    assert "### Prompt für AI-Fix" in text


def test_bug_pull_has_drift_note() -> None:
    text = read("tools/bug_pull.py")
    assert "bug_fetcher" in text


def test_options_db_section() -> None:
    text = read("options/MMCOptions.gd")
    assert "func _bug_db_section() -> void:" in text
    assert "func _on_bug_pull_pressed() -> void:" in text
    assert 'get_node_or_null("/root/BugFetcher")' in text
    assert "is_enabled()" in text
    assert "OPT_BUG_DB_PULL" in text
    assert "BugFetcher." not in text


def test_loc_db_keys() -> None:
    text = read("scripts/core/loc.gd")
    for key in ["OPT_BUG_DB_PULL", "OPT_BUG_DB_PULLING", "OPT_BUG_DB_PULLED", "OPT_BUG_DB_EMPTY"]:
        assert key in text, key
