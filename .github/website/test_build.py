import tempfile
import unittest
from pathlib import Path
from build import PACKAGES, render


class ReleaseSite(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.source = Path(temp.name)
        self.site = self.source / "site"
        for folder in ("game/assets", "game/src", "docs", "site/assets"):
            (self.source / folder).mkdir(parents=True)
        (self.source / "game/src/run.gd").write_text('const MAPS = ["Beach","World Tour","Ice"]')
        for image in ("camera0", "camera1", "camera2", "camera3", "route0", "route2"):
            (self.source / f"game/assets/{image}.jpg").write_bytes(b"new preview")
        (self.source / "docs/new-car.png").write_bytes(b"screenshot")
        self.release = dict(tag_name="v1.2.3", draft=False, prerelease=False,
                            body="**New cars**\n* A <script> & a new road\n### Install\nSkip this",
                            assets=[dict(name=n, state="uploaded", size=20)
                                    for n in [*PACKAGES, "SHA256SUMS"]])

    def build(self, images=()):
        render(self.release, self.source, self.site, images)
        return (self.site / "index.html").read_text()

    def test_next_release_replaces_every_section(self):
        page = self.build(["docs/new-car.png"])
        self.assertIn("What’s new in v1.2.3", page)
        self.assertIn("New cars", page)
        self.assertIn("&lt;script&gt; &amp;", page)
        self.assertNotIn("Skip this", page)
        for name in PACKAGES:
            self.assertIn("releases/download/v1.2.3/" + name, page)
        self.assertIn('route2.jpg?v=v1.2.3', page)
        self.assertIn('new-car.png?v=v1.2.3', page)
        self.assertEqual(page, self.build(["docs/new-car.png"]))
        self.release.update(tag_name="v1.2.4", body="Fixed sound")
        (self.source / "game/assets/camera0.jpg").write_bytes(b"replacement")
        page = self.build()
        self.assertNotIn("v1.2.3", page)
        self.assertNotIn("new-car.png", page)
        self.assertIn("Fixed sound", page)
        self.assertEqual((self.site / "assets/camera0.jpg").read_bytes(), b"replacement")

    def test_invalid_releases_do_not_publish(self):
        for change in [dict(prerelease=True), dict(draft=True), dict(tag_name="../bad"), dict(assets=[])]:
            with self.assertRaises(ValueError):
                render({**self.release, **change}, self.source, self.site, [])
        self.assertFalse((self.site / "index.html").exists())


if __name__ == "__main__":
    unittest.main()
