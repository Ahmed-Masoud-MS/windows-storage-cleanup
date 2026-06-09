---
name: windows-storage-cleanup
description: >-
  Free up disk space on a Windows PC by reporting and cleaning regenerable
  caches and system junk — temp files, Windows Update download cache, error
  reports, browser/Teams caches, dev-tool caches. Use when a Windows machine
  is low on disk space, when asked to clean up a PC, or when working on a
  client computer that must be treated with maximum care. Scan-first workflow;
  hard rules forbid touching any user or client data.
---

# Windows storage cleanup (client-machine safe)

Run the bundled script — it encodes the whole workflow:

```powershell
scripts\cleanup.ps1            # SCAN: report only, changes nothing
scripts\cleanup.ps1 -Clean     # CLEAN: Tier-1 auto, Tier-2 asks Y/N each
```

Or without a console: double-click `Scan.bat` / `Clean.bat`
(right-click → *Run as administrator* to also clean system-wide items).

## Hard rules — this is often SOMEONE ELSE'S computer

1. **Never delete user or client data.** Documents, Desktop, Downloads,
   Pictures, OneDrive/SharePoint synced folders, network drives, mail data
   (.pst/.ost), and anything a person created are absolutely off-limits —
   even if they look old, even if they are huge. Reporting their size is
   fine; deleting is not your call.
2. **Scan before clean.** Always run the report first and show it. Get
   consent before `-Clean` on a machine that is not yours.
3. **Only regenerable data is auto-cleaned** (Tier 1): user/Windows temp
   files older than 2 days, legacy web cache, error reports, npm/pip caches,
   Windows Update *download* cache (installed updates are unaffected),
   Delivery Optimization cache.
4. **Anything with a side effect asks first** (Tier 2): browser HTTP caches
   (browsers should be closed), classic Teams cache (next start is slower),
   Recycle Bin (may hold files the owner wants back — warn explicitly),
   DISM component-store cleanup (slow).
5. **Never** edit the registry, stop/disable services, uninstall software,
   delete other user profiles, or run third-party "cleaner" tools.
6. **Windows.old** is never deleted by hand — point to Disk Cleanup
   (`cleanmgr`) → "Previous Windows installation(s)".
7. **Locked files are skipped, never forced.** No `takeown`, no `icacls`,
   no killing processes to free a file.
8. **Report honestly**: free space before and after, what was cleaned, what
   was skipped and why (e.g. not elevated).

## Where the space usually is

| Location | What it is | Typical size |
|---|---|---|
| `%TEMP%`, `C:\Windows\Temp` | Temp files apps never clean up | 1–20 GB |
| `C:\Windows\SoftwareDistribution\Download` | Already-installed update downloads | 1–10 GB |
| `%LOCALAPPDATA%\...\Cache` (Edge/Chrome/Brave) | Browser HTTP caches | 1–5 GB each |
| `%APPDATA%\Microsoft\Teams` | Classic Teams cache | 0.5–3 GB |
| `C:\Windows.old` | Previous Windows after upgrade | 10–30 GB |
| `%LOCALAPPDATA%` top folders | Caches of uninstalled apps | varies |

## Leftovers from uninstalled apps

The scan lists the 10 largest `%LOCALAPPDATA%` folders. Cross-check against
installed programs (`Get-Package` / Settings → Apps). A folder whose app is
gone can be deleted — but verify by eye first, and on a client machine ask
the owner. Never assume.
