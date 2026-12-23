# RydeME Partner v0.5.0

[Download the Windows installer ZIP](https://github.com/diskondire/RydeME-Partner/releases/download/v0.5.0/RydeME-Partner-0.5.0.zip)

## What's new

- Booking cards show why the rider is travelling. Time of day, nearby destinations and checked routes shape requests.
- Hotel, Motel, Inn and Resort Transfers work both ways. Airport transfers take priority on trips between accommodation and the airport.
- RydeBike recognises a free rear seat on supported two-person motorcycles. Stop close to the rider. If mounting stalls within two metres for five seconds, the mod can try direct seating once.
- Revised fares include longer pickup allowances, Group and RydePool supplements and new daily, weekly and shift rewards. Rating affects the maximum trip distance.

## Install or update

Requires Windows, GTA VI 1.0.2.1, VISE 0.9.5 with Luau and shared libraries, and Python 3.10 or newer.

1. Close the game and launcher. Back up the entire scripts folder, including hidden receipts and profile data.
2. Extract the ZIP and run `python RydeME-Partner-0.5.0.py`. Confirm the game folder. Use F to change it.
3. Choose 1 to install and 2 to verify. Keep the installer for rollback with option 3. Option 4 syncs RydeME.ini with the game closed.

An unmodified managed v0.4.0 installation can upgrade directly. Restore the original files first if you have a private test build or edited scripts. Custom fare settings are retained. The complete old default pricing set migrates to the new defaults.

## Testing and known limits

One motorcycle model completed two normal mounts in live testing. Other models and the direct seating path need further live testing. Passenger creation can still cause brief stutters. Stops use the original coordinates and route checks. Dedicated valet areas have not been verified.

[Driver guide and credits](https://github.com/diskondire/RydeME-Partner/blob/v0.5.0/pro/README.md)

Location data and derived annotations use [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Original positions from [Ober Driver by armaku](https://github.com/armaku-mods/OberDriver) (c) 2026, with contributions from [gtadb.org](https://gtadb.org) and its contributors. RydeME adds semantic tags and search indexes.
