RydeME Partner 0.5.2 | GTA VI 1.0.2.1 | Windows | VISE 0.9.7

Extract the ZIP outside the game. Install the complete VISE 0.9.7 runner
separately. Close the game, launcher and settings watcher. Back up your
scripts folder, including hidden receipts, .data and settings, plus your
profiles and story saves. Choose ONE installation method.

Python installer (recommended for upgrades)
Run this command in PowerShell inside the extracted folder with Python 3.11.
  python .\RydeME-Partner-0.5.2.py
Press F and choose the game folder containing vise-bundle.json and scripts.
Check the destination every time. Choose 1 to install. Reopen the installer
and select the same folder for option 2 to verify. Stop on conflicting files.
Keep the installer. With the game and watcher closed, option 3 restores the
previous recognized installation or removes a fresh install. Keep your
latest driver data and preserve any configuration edits before rollback.

Manual installation (fresh installs only)
Copy the scripts folder from Manual Installation into the game folder.
Merge the folders and skip identical shared files. Stop on differences.
Do not overlay a managed install. To roll back, use your backup to restore
replaced files and remove only files added by this ZIP. Keep your saves,
profiles, settings and .data. No rollback receipt is created by copying.

Start the game and check vise.log for v0.5.2 loaded. Select a driver in the
RydeME phone app, enter an eligible vehicle and go online. Each booking
needs a response. Developer earnings are simulated and have no payout.

Optional configuration
Defaults work without the Optional folder. With the game closed, use option
4 to create or sync RydeME.ini. Keep its matching baseline beside it.
Copy Optional/messages.json into scripts/rydeme/config/ only if you have
no custom messages. Keep Optional/sync.py with the extracted package.
From the extracted folder, substitute the correct path in this command.
  python .\Optional\sync.py "C:\Example\Game\scripts"
Append --watch for live edits. Stop the watcher before changing versions.

SHA256SUMS.txt covers all other files. See LICENSE.txt and the licenses in
Manual Installation/scripts. Original code by armaku. VISE by letilav0.
Full credits and the driver guide are available at
https://github.com/diskondire/RydeME-Partner/tree/main/rydeme-partner
