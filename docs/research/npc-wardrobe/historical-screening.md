# Historical passenger screening

[Wardrobe overview](README.md) · Pre-integration evidence · 24–25 December 2026

**The 523 shortlisted records and 521 Developer trial pairs answer different questions.** The first number describes an offline selection exercise. Two later exclusions reduced the trial population. Exact clothing readback, visual acceptance and a complete journey are separate milestones.

## Provenance and method

The standalone screen used a catalogue and recorded readbacks outside RydeME. It did not execute a RydeME commit. The public comparison point is the [Developer trial record](https://github.com/diskondire/RydeME-Partner/blob/975a1103502b9b006243120f53b14f5d8d2e96c8/docs/testing/0.5.5-dev10-wardrobe.md#L5-L19) on `testing/v0.5.5-dev.14` at `975a1103502b9b006243120f53b14f5d8d2e96c8`. The evidence below predates the [contextual selector study](README.md). Earlier screen groups and later integration stages have different definitions.

Check unique model keys, retain one preferred model–outfit pair per candidate and compare the ordered components with the prior record. Divide candidates by ordinary or context-specific use and prior readback. Keep unverified and mismatching readbacks visible. Of 1,277 models reviewed, 754 were outside the shortlist.

| Screen group | Candidates | Prior evidence | Requiring outfit restrictions |
| --- | ---: | --- | ---: |
| General, matched | 197 | Exact component readback | 128 |
| General, untested | 73 | Catalogue only | 73 |
| Context-specific, matched | 198 | Exact component readback | 114 |
| Context-specific, remaining | 55 | 54 catalogue only, one colour discrepancy | 54 |

## Results and limitations

- The four rows total 523. Of those, 395 had prior exact readback. The 197 general matches included 69 that passed the clothing screen across all reviewed looks. That does not certify vehicle fit.
- Round-trip checks covered 15,299 ordered components, 14–61 per look. A single generated module would have been 892,256 bytes against a 262,144-byte watcher limit. Fourteen smaller modules passed static validation. No catalogue or runtime module is distributed here.
- Exercise five synthetic seat cases per candidate (2,615 total), 523 three-rider shared trips, 8,368 expected rejections and 10,000 repeated synthetic rides in one simulated vehicle. Inject wrong seats and vehicles, timeouts, duplicates, seat loss, cancellation and stale events. The simulator checks its scripted state transitions. It does not sample real entry, movement, retention or dismissal.
- A later retained native trial reproduced a 41-expected versus 40-observed component mismatch in three isolated attempts at four read times each. A component conflict is plausible. No visual cause or general rule for other looks was established. The earlier colour difference also remained excluded.

**Owner decision and next action.** The owner authorized the restricted Developer trial. General passenger adoption remains open. Maintain exclusions, use exact model–outfit identity and focus any authorized native checks on missing evidence. Historical failure records remain relevant after subsequent successes. Private inputs are excluded, so only the aggregate arithmetic and method are public.
