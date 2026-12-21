<img src="pro/scripts/media/rdyeme_icon.png" width="112" alt="RdyeMe Partner">

# RdyeMe Partner v0.3.4.7

**Development build** · Windows · GTA VI 1.0.2.1 · VISE 0.9.1 · VODKA 0.7.7 target

Drive solo, pick up two friends together, or collect two riders at separate stops. Choose services on the phone, accept a fare from the HUD and track your rating and earnings.

## Try driver profiles

Choose a driver when the app first opens. Switch later from **Career → Driver profiles** between jobs.

| Profile | What happens |
| --- | --- |
| Main | Continues the existing career for the current story save. Highlighted at startup. |
| Profile 2 | Starts a second career across story saves. Normal profiles share safety holds and pay the current character. |
| Developer | Starts at Gold with a 5.00 rating. Test rides simulate earnings and never credit the game account. |

Choose **Developer → Home → Generate request**, then close the phone. One tap produces at most one offer. After the request ends the driver returns offline. Change test options through **Career → Driver profiles → Developer tools**. Switch Shared off through **Career → Partner programme → Booking preferences**.

## Safety and service stops

Two qualifying collisions end a normal passenger ride. Saver allows three strikes. Severe damage can still end any ride immediately. The game does not confirm fuel purchases to this mod. A sustained stop beside a pump starts a visible timer. See the [rules and test checklist](pro/README.md#passenger-safety-and-pump-stops).

## Install the development build

[Download v0.3.4.7 Full ZIP](https://github.com/diskondire/RydeME-Partner/raw/refs/heads/develop/releases/v0.3.4.7/RdyeMePartner-0.3.4.7-Full.zip) · [Installation and rollback](pro/README.md) · [v0.4 handoff](docs/RdyeMePartner-v0.4-Handoff-0.3.4.7.md)

The Full ZIP includes all 41 shared VISE 0.9.1 library files and the mod. It requires the installed VISE 0.9.1 core and Luau plugin. Use the [mod-only ZIP](releases/v0.3.4.7/RdyeMePartner-0.3.4.7.zip) if you already have the complete VISE library and want to preserve edits.

Close the game and back up scripts. Extract the ZIP and merge its scripts folder into the game root. Existing Python-managed installations should read the migration instructions first. No Python is needed to play.

[Changelog](CHANGELOG.md) · [Source](pro/scripts/) · [Offline tests](pro/tests/) · [Roadmap](pro/ROADMAP.md) · [Known limitations](pro/README.md#verification) · [Previous candidate](releases/v0.2.3/)

Based on [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver) under the [MIT license](LICENSE). Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Full credits](pro/README.md#credits).
