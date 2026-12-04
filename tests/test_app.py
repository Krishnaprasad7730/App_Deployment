from pathlib import Path

APP_FILE = Path(__file__).parent.parent / "app" / "index.html"


def test_application_file_exists():
    assert APP_FILE.exists()


def test_application_content():
    content = APP_FILE.read_text()

    assert "Employee Portal" in content
    assert "AWS EKS DevOps POC" in content
    assert "Jenkins" in content
    assert "ArgoCD" in content
