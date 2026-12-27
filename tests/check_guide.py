"""Check the links used by the published guide."""
from pathlib import Path

root = Path(".")
guide = (root / "README.md").read_text(encoding="utf8")
targets = ["docs/PLAY.md", "docs/BUILD.md", "docs/APP.md", "docs/DESIGN.md",
           "docs/TESTS.md", "CONTRIBUTING.md"]
for target in targets:
    href = f"https://github.com/FuzzyLogic112/pelagia-emergence/blob/main/{target}"
    assert f"]({href})" in guide, f"Missing guide link to {target}"
    assert (root / target).is_file(), f"Missing {target}"
