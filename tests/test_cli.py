"""Integration tests. Each case creates its own tiny Godot project."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get("GODOT", "godot")


class CheckerTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="path check ")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.write("project.godot", "config_version=5\n")

    def write(self, name, content=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content, encoding="utf-8")
        return path

    def cli(self, *args, status=0):
        result = subprocess.run(
            [GODOT, "--headless", "--no-header", "--path", str(ROOT),
             "--script", "check.gd", "--", str(self.root), *args],
            text=True, capture_output=True, encoding="utf-8", timeout=30,
        )
        self.assertEqual(result.returncode, status, result.stdout + result.stderr)
        self.assertNotIn("SCRIPT ERROR", result.stderr)
        return result.stdout

    def scan(self, status=0):
        return json.loads(self.cli("--json", status=status))

    def test_correct_paths_and_spaces(self):
        self.write("project.godot", '[application]\nrun/main_scene="res://map.tscn"\n')
        self.write("map.tscn", '[ext_resource path="res://art/Verão 1.png" id="1"]\n')
        self.write("art/Verão 1.png")
        self.assertEqual(self.scan(), dict(files=2, references=2, issues=[], errors=[]))

    def test_incorrect_directory_and_filename_case(self):
        self.write("Icons/Face.png")
        self.write("project.godot", '[application]\nconfig/icon="res://icons/face.PNG"\n')
        issue, = self.scan(1)["issues"]
        self.assertEqual(issue, dict(source="res://project.godot", line=2,
                                    kind="case_mismatch", path="res://icons/face.PNG",
                                    matches=["res://Icons/Face.png"]))

    def test_missing_and_autoload(self):
        self.write("project.godot", '[autoload]\nGame="*res://state.gd"\n')
        self.write("scene.tscn", '[gd_scene format=3]\n\n'
                   '[ext_resource type="Script" uid="uid://abc" path="res://main.gd" id="1"]')
        issues = self.scan(1)["issues"]
        self.assertEqual([(i["kind"], i["path"], i["line"]) for i in issues], [
            ("missing", "res://state.gd", 2), ("missing", "res://main.gd", 3)])
        self.assertIn("res://scene.tscn:3  missing  res://main.gd", self.cli(status=1))

    def test_relative_reference(self):
        self.write("data/items/a.tres", '[ext_resource id="2" path=".././shared.tres"]')
        self.write("data/shared.tres", "[gd_resource]\n")
        self.assertEqual(self.scan()["references"], 1)

    def test_cannot_escape(self):
        self.write("a/b.tscn", '[ext_resource path="../../other.gd"]\n'
                               '[ext_resource path="res://../other.gd"]')
        issues = self.scan(1)["issues"]
        self.assertEqual([i["kind"] for i in issues], ["outside_project"] * 2)

    def test_ignores_comments_strings_cache_and_non_paths(self):
        self.write("project.godot", '[application]\nrun/main_scene="uid://a"\n'
                   '[other]\nconfig/icon="res://example"\n')
        self.write("one.tscn", ';[ext_resource path="res://not_a_path"]\n'
                   'text = "res://documentation"\n[ext_resource path="uid://x"]\n')
        self.write(".godot/tmp.tscn", '[ext_resource path="res://bad"]')
        self.write("ignored/.gdignore")
        self.write("ignored/old.tres", '[ext_resource path="res://bad"]')
        report = self.scan()
        self.assertEqual((report["files"], report["references"]), (2, 0))

    def test_ambiguous_names(self):
        self.write("art/Rock.png")
        if (self.root / "art/rock.png").exists():
            self.skipTest("Requires a case-sensitive filesystem")
        self.write("art/rock.png")
        self.write("rock.tres", '[ext_resource path="res://art/rock.png"]')
        issue, = self.scan(1)["issues"]
        self.assertEqual(issue["kind"], "ambiguous_case")
        self.assertEqual(issue["matches"], ["res://art/Rock.png", "res://art/rock.png"])

    def test_symbolic_link_loop(self):
        try:
            (self.root / "cycle").symlink_to(self.root, target_is_directory=True)
        except (OSError, NotImplementedError):
            self.skipTest("Cannot create symlinks here")
        self.assertEqual(self.scan()["files"], 1)

    def test_invalid_project(self):
        (self.root / "project.godot").unlink()
        self.assertIn("project.godot", self.scan(2)["errors"][0])

    def test_does_not_execute_or_modify_game(self):
        self.write("project.godot", '[autoload]\nGame="*res://state.gd"\n')
        self.write("state.gd", "This is intentionally invalid GDScript.\n")

        def snapshot():
            return {p.name: p.read_bytes() for p in self.root.iterdir()}

        before = snapshot()
        self.assertEqual(self.scan()["references"], 1)
        self.assertEqual(before, snapshot())


if __name__ == "__main__":
    unittest.main()
