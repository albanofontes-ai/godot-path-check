# Godot Path Check

Catch missing files and case mismatches in Godot 4 before exporting a game.
Works as an editor add-on or a standalone command. Written in GDScript. No network access or extra packages.

[Guia em português](README.pt-PT.md) · [MIT license](LICENSE)

A scene can refer to `res://icons/face.png` while the file is actually
`res://Icons/Face.png`. On Windows that can go unnoticed until the project
is exported. The checker compares each path with the names returned by
the filesystem and reports the source line.

```text
res://ui/player.tscn:4  case_mismatch  res://icons/face.png
    On disk: res://Icons/Face.png
```

## In the editor

1. Copy the `addons/godot_path_check` folder into your game's `addons` directory. Keep the MIT license with distributed copies.
2. Enable **Godot Path Check** in **Project → Project Settings → Plugins**.
3. Save your changes, then choose **Project → Tools → Check resource paths**.
4. Review the report. **Copy report** copies the text to your clipboard. The checker leaves your files unchanged.

## From the command line

Use a Godot 4 editor executable. Tested with Godot 4.8 on Linux.
Run these commands from the root of this repository, with the path to your game **after** the double dash.

```sh
godot --headless --path . --script check.gd -- "../My Game"
godot --headless --no-header --path . --script check.gd -- "../My Game" --json
```

On Windows you can use the console executable in PowerShell.

```powershell
& "C:\Tools\Godot_console.exe" --headless --path . --script check.gd -- "D:\Games\My Game"
```

Replace the example paths with your own. The standalone command reads files from the target directory without starting the target project, importing its assets or running its scripts. A relative path is resolved from the checker's root. With no path it scans the checker itself.

| Exit code | Meaning |
| --- | --- |
| 0 | All checked paths matched |
| 1 | At least one finding |
| 2 | Invalid arguments, invalid project or incomplete scan |

## What it checks

- Single-line `[ext_resource]` entries in `.tscn` and `.tres`, including relative paths.
- Literal `res://` entries for the main scene, icon, boot splash and autoloads in `project.godot`.
- Missing files, differences in case, names that differ only by case and references outside the project root.

A **missing** finding means the path is absent from the scanned file index.
Godot may still resolve it through a UID. The checker skips links, generated caches,
version control directories and folders marked with `.gdignore`. It does not resolve
UID-only references or inspect binary resources, script expressions, dynamic loads or export filters.
It checks saved files synchronously. For large projects, run the standalone command.
Always test the exported build as well.

## Tests and contributions

To run the integration tests, install Python 3.9+ and make `godot` available on your PATH, or set the `GODOT` environment variable to the executable path.

```sh
python3 -m unittest discover -s tests -v
```

For bug reports, include the Godot version, operating system, a minimal sample using fictional filenames and the expected result. Please keep private game assets out of reports.
