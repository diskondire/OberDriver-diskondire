# RydeME Partner v0.3.4.11

**Experimental Windows baseline · GTA VI 1.0.2.1 · VISE 0.9.5 or 0.9.1**

Download [the RydeME Partner 0.3.4.11 ZIP](RdyeMePartner-0.3.4.11.zip) under Assets for manual installation. A complete VISE installation is required. The ZIP leaves shared SDK libraries untouched.

## Changes

- Group pickups now have updated spawning and recovery logic, including a single-rider fallback.
- The mod tracks paid riders after they exit and checks distance before cleanup.
- New collision timing diagnostics help investigate impact handling.

## Known issues

**Crash during a pickup after a cinematic jump.** In one session on VISE 0.9.5, both riders had spawned and were walking toward the vehicle when the game crashed. The launcher recorded an access violation in the NVIDIA graphics driver module `nvwgf2umx.dll`. No Luau exception was logged. The trigger is unknown. Neither boarding nor frame generation has been established as the cause. This release does not fix the crash.

**Passenger spawning.** Brief stutters can still occur as riders appear. Two-passenger pickups need further live testing.

## Installation

1. Exit the game and launcher. Back up scripts, including hidden receipts
   and scripts/.data, outside the game directory.
2. Install the complete VISE runner bundle with its Luau plugin and shared
   libraries. Use VISE 0.9.5 or 0.9.1. Check scripts/lib/vise_helpers.luau.
   If missing, repair the matching VISE bundle before continuing.
3. Disable the original driver script. When switching from a prior Python
   install move its scripts/.rdyeme-<old version>.json receipt to the backup.
   Leave matching v0.3.4.11 receipts alone.
4. Extract the ZIP to a temporary folder. Copy only the scripts folder
   into the game root beside vise.ini. Merge folders, replacing matching
   mod files. Keep all existing VISE libraries, other mods and driver data.
5. Restart. Look for v0.3.4.11 loaded in vise.log.

## Removal and rollback

Close the game. Remove only the mod files listed under scripts in this
archive and move any matching version receipt to your backup. Restore the
previous mod files and matching receipt from your backup to roll back.
Keep scripts/.data, the VISE files, other mods and your game saves.

## Verification

All 21 offline suites passed. The prepared ZIP matches all 71 runtime files. A clean in-game ZIP install remains untested.

Pending live checks include three group trips, cleanup beyond 180 m after drop-off, impact timing and another pickup after a cinematic jump. Repeat with only the frame generation unlock disabled first. If the crash recurs, compare with frame generation off.
