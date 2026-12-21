# RydeME Partner v0.3.4.7

Experimental Windows release for GTA VI with VISE. This build improves passenger spawning and boarding, including a fallback when the second rider cannot find a suitable pavement position.

> [!WARNING]
> **2 PAX spawning** — Two-passenger pickups can have spawning issues. The issue is under review and a hotfix is underway. This ZIP does not include the hotfix.

> [!WARNING]
> **NPC spawning on VISE 0.9.1**
> You may notice a brief stutter as you approach a pickup and a passenger appears. On group rides, you may feel a second stutter when the next passenger spawns. Testing with v0.3.4.7 confirmed delays during NPC creation, but the logs cannot distinguish time spent in VISE from time spent in GTA VI.

## Install or update

1. Finish your ride and close the game and launcher. Back up scripts including
   hidden files. Keep a copy of any custom configuration.
2. Extract this ZIP to a temporary folder. Copy ONLY the scripts folder into
   the game root beside vise.ini and merge folders. Do not replace the whole
   scripts directory. Disable any original OberDriver entry first.
3. Check scripts/rdyeme_partner.luau exists, without a nested scripts/scripts.
   Launch the game. Look for [RdyeMe] v0.3.4.7 loaded in vise.log.

Already on the Python-installed v0.3.4.7? No installation is needed.
Older Python installs: move the old scripts/.rdyeme-<version>.json receipt
to your backup before merging. Keep it for rollback. This ZIP does not
migrate legacy Ober Pro installations or preserve edits to packaged files.
Replace only matching mod files. Keep scripts/.data and other mods intact.
After switching to ZIP, use manual upgrades and rollback.

To remove, close the game and remove only the files inside this archive's
scripts folder from the corresponding locations. For rollback restore those
files and any matching receipt from the same backup. Keep driver data.
Never remove the whole scripts, lib or media directory.

Credits

Original code by armaku, MIT. See LICENSE. The destination data comes from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver), with some positions from [gtadb.org](https://gtadb.org) and contributors under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The fork renames modules and adjusts references. The Inter and Noto Sans CJK licenses are in scripts/media. Phone drawing follows Sylvester404's VICEHUSTLING approach. VISE by letilav0.

Map data from [Open GTA 6 Map](https://github.com/fbritoferreira/gta6/tree/3524ee3cd83e498661b2cdd117847ae01b684bd8) by fbritoferreira and contributors. Converted 58 gas stations and 19 Pay 'n' Spray locations to world coordinates and estimated heights using nearby Ober Driver drop points. The adapted data in rdyeme_facilities.luau is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

MIT License

Copyright (c) 2026 armaku

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

[ZIP source](https://github.com/diskondire/RydeME-Partner/commit/2f591a3472ad9edf1fc13e633d4465339214dd68) · [SHA-256 checksum](SHA256SUMS)
