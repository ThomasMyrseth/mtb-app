import pytest
from app.utils.creators import load_creators


def test_load_creators_from_csv(tmp_path):
    csv_file = tmp_path / "creators.csv"
    csv_file.write_text("username\nredbullbike\nmattjonesmtb\nbernard_kerr\n")
    creators = load_creators(str(csv_file))
    assert creators == ["redbullbike", "mattjonesmtb", "bernard_kerr"]


def test_load_creators_strips_whitespace(tmp_path):
    csv_file = tmp_path / "creators.csv"
    csv_file.write_text("username\n  redbullbike  \n mattjonesmtb\n")
    creators = load_creators(str(csv_file))
    assert creators == ["redbullbike", "mattjonesmtb"]


def test_load_creators_skips_empty_lines(tmp_path):
    csv_file = tmp_path / "creators.csv"
    csv_file.write_text("username\nredbullbike\n\nbernard_kerr\n")
    creators = load_creators(str(csv_file))
    assert creators == ["redbullbike", "bernard_kerr"]


def test_load_creators_file_not_found():
    with pytest.raises(FileNotFoundError):
        load_creators("/nonexistent/path/creators.csv")
