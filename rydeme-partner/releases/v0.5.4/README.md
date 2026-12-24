# RydeME Partner v0.5.4

## What's new in v0.5.4

- **Multi-stop Group and RydePool journeys:** Group carries two or three riders from one pickup to up to three destinations. RydePool collects two or three riders separately and supports shared or individual destinations. Each booking retains one quote, one final payment and one review.
- **Passenger behaviour:** Wider pavement searches help third-rider placement; staggered spawning, distinct boarding approaches, varied passenger models and accessible-building entry improve pickup handling. RydePool guidance identifies the next rider and stop, including the third passenger. An initial missed spawn check retries on the next tick.
- **Booking HUD and phone:** The compact HUD organizes fare, booking type, ETA and countdown, wraps long names and summarizes intermediate stops when needed. The phone shows the complete route and explicit Decline / Accept ride choices.
- **Activity and receipts:** Browse three rides per page, inspect route receipts with up to six stops, and open Ride performance for timing, comfort, driving, tips and deductions. Earnings includes ride summaries and driving insights; older missing measurements remain blank or dashed.
- **Career:** Driver benefits, booking preferences and support are grouped together, with eligibility and dispatch timing displayed in the benefits views.
- **Visual polish:** Softer Ride Types vehicle-image and highlight tints retain the original artwork.
- **Compatibility:** Targets GTA VI 1.0.2.1 on Windows with VISE 0.9.8; job GPS routing preserves personal waypoints. The combined release ZIP includes Python-assisted upgrades and manual fresh installation.
- **Developer testing:** Route filters cover three-pickup RydePool bookings with one, two or three destinations; simulated bookings do not pay real money.

Long-distance fare incentives remain disabled pending approval of rates and balancing. Full native route, boarding, exit and visual checks remain open; see the [stable v0.5.4 verification record](../../../docs/testing/0.5.4-evidence.md).

## Installation

Download RydeME-Partner-0.5.4.zip and verify it against SHA256SUMS.txt. Extract outside the game. Use the full VISE 0.9.8 runner for GTA VI 1.0.2.1 on Windows. Close the game and back up scripts, profiles and saves. Follow README.txt. Use the Python installer for upgrades or copy Manual Installation/scripts for a fresh install.

## Known issues

Passenger spawning can still stutter. VISE Menu performance warnings remain under investigation. The cause of a reported graphics driver crash after a cinematic jump is unknown. Stable startup was observed after reload. Full live routes still need verification.
