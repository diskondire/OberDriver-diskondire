<img src="pro/scripts/media/rdyeme_icon.png" width="112" alt="RdyeMe Partner">

# RdyeMe Partner v0.3.3

**Development build** · Windows · GTA VI 1.0.2.1 · VISE 0.9.1 · VODKA 0.7.7 target

Drive solo, pick up two friends together, or collect two riders at separate stops. Choose services on the phone, accept a fare from the HUD and track your rating and earnings.

## Try driver profiles

Go offline and open **Career → Driver profiles**.

| Profile | What happens |
| --- | --- |
| Main | Continues the existing career for the current story save. Selected on script startup. |
| Profile 2 | Starts a second career across story saves. Normal profiles share safety holds and pay the current character. |
| Developer | Starts at Gold with a 5.00 rating. Test rides simulate earnings and never credit the game account. |

Select **Developer** to open the test controls. To test the Gold benefit, press Back twice, select **Partner programme → Booking preferences** and disable Shared bookings.

## Run the development build

Start with the [setup and rollback guide](pro/README.md). From the repository root run `python pro/tools/build.py` with Python 3.10 or newer to build a local installer. The GitHub source archive is a development checkout. A ready-to-extract release ZIP is planned for v0.4.

[Changelog](CHANGELOG.md) · [Source](pro/scripts/) · [Offline tests](pro/tests/) · [Roadmap](pro/ROADMAP.md) · [Known limitations](pro/README.md#verification) · [Previous candidate](releases/v0.2.3/)

Based on [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver) under the [MIT license](LICENSE). Adapted destination data is licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). [Full credits](pro/README.md#credits).
