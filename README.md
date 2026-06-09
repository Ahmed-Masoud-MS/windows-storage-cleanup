# 🧹 Windows Storage Cleanup

Find out what is eating a Windows PC's disk space — and clean it **safely enough to run on a client's computer**.

No installer, no dependencies, no third-party "cleaner" engines. One PowerShell script that works on every Windows 10/11 machine out of the box, in two modes:

- **Scan** — reports what is taking space. Changes *nothing*.
- **Clean** — removes only data Windows and apps rebuild on their own, and asks Y/N before anything with a side effect.

## Quick start (no terminal needed)

1. Download or clone this repo onto the PC
2. Double-click **`Scan.bat`** → read the report
3. Double-click **`Clean.bat`** → cleans safe caches, asks before everything else

Right-click → **Run as administrator** to also clean system-wide items
(Windows temp, Windows Update download cache, system error reports).

Prefer a terminal?

```powershell
.\scripts\cleanup.ps1           # scan
.\scripts\cleanup.ps1 -Clean    # clean
```

## What it cleans

| Tier | Behavior | Items |
|------|----------|-------|
| **1 — automatic** | Regenerable, zero risk | Temp files older than 2 days, legacy web cache, error reports, npm/pip caches, Windows Update *download* cache, Delivery Optimization cache |
| **2 — asks Y/N each** | Minor side effects | Browser HTTP caches, classic Teams cache, Recycle Bin (with an explicit warning), DISM component-store cleanup |
| **Report-only** | Your decision | Windows.old, hibernation file, largest LocalAppData folders, leftovers of uninstalled apps |

## What it will NEVER touch — the client-machine guarantee

- ❌ **Documents, Desktop, Downloads, Pictures** — no user-created file, ever
- ❌ **OneDrive / SharePoint synced folders** and network drives
- ❌ **Browser profiles, passwords, cookies, sessions** (cache ≠ profile — only caches are cleaned)
- ❌ **Outlook data** (.pst/.ost), mail, photos
- ❌ Registry edits, service changes, uninstalling software
- ❌ Other user accounts' files
- ❌ Locked/in-use files — skipped, never forced

The Recycle Bin is only emptied after an explicit *yes*, with a warning — on someone
else's PC it may hold files they still want back.

## Using it as an agent skill

This repo doubles as a plug-and-play skill for AI coding agents: point your agent
at the repository (or drop the folder into its skills directory) and
[SKILL.md](SKILL.md) gives it the complete methodology — scan-first workflow, the
tier system, and the hard "never touch client data" rules baked in as
non-negotiables.

## License

MIT — see [LICENSE](LICENSE).
