import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from generate_html import generate_html, CSV_PATHS


def test_html_contains_three_tabs():
    html = generate_html()
    assert html.count('data-tab=') >= 3


def test_html_contains_characters_tab():
    html = generate_html()
    assert "Characters" in html


def test_html_contains_enemies_tab():
    html = generate_html()
    assert "Enemies" in html


def test_html_contains_bosses_tab():
    html = generate_html()
    assert "Bosses" in html


def test_html_contains_character_id():
    html = generate_html()
    assert "dr_fleisch" in html


def test_html_contains_enemy_id():
    html = generate_html()
    assert "Clipboard Karen" in html


def test_html_filter_input_present():
    html = generate_html()
    assert '<input' in html
    assert 'filter' in html.lower()


def test_html_sortable_header():
    html = generate_html()
    assert "sortable" in html or "onclick" in html


def test_html_output_is_valid_structure():
    html = generate_html()
    assert html.strip().startswith("<!DOCTYPE html>")
    assert "</html>" in html
