# Publishing research on develop

[Research register](README.md) · [Master Coordination](../ai/MASTER-COORDINATION.md) · [Master Specification](../ai/master-specification.md)

The owner adopted this workflow on 26 December 2026. Use it for every RydeME Partner research assignment. Each assignment listed in the register owns one topic folder. The publication coordinator maintains the central register and shared references, reviews the public material and integrates contributions one at a time.

## Research owner

1. **Identify the source.** Fetch `origin/develop` and record its exact commit. Check for pending work and coordinate the files you intend to change. If a run is underway, leave it on its recorded source and prepare its publication separately. Record the actual source of each experiment, even when it differs from the publication base.
2. **Isolate the work.** Use a clean detached worktree at the verified commit. If the coordinator supplies a shared preparation commit, verify its parent and use your assigned checkout. Preserve existing working copies. Do not create a testing branch.
3. **Maintain one topic entry point.** Start at `docs/research/<topic>/README.md`. Put the conclusion, evidence status, source branch, full SHA, roadmap version and next decision near the top. Link detailed reports, small data files and standalone scripts with relative URLs. Use permanent GitHub commit links for code references. Include enough information to understand the result without a private chat or workstation.
4. **Retain earlier evidence.** Add a dated section or linked supplement when a method, dataset or result changes. Identify what changed and why. Preserve prior failures, conflicting outcomes and limitations. Keep stable links or a forwarding page when moving material. Do not rerun completed investigations simply to publish them.
5. **Validate and hand off.** Review every staged file and the commit message for privacy. Check links and run any included analysis as documented. Commit only the assigned folder locally. Give the coordinator the commit SHA, source baseline, changed paths, validation results, limits, open questions and proposed register row. Coordinate shared-folder contributions with the lead. Leave the register and remote integration to the coordinator.

## Evidence to include

| Evidence | What readers need |
| --- | --- |
| Source findings | Module and revision, relevant conditions, observed code path and defect impact. Distinguish a reproduced failure from a plausible risk. |
| Offline experiments | Fixtures, units, population, sample sizes, seeds, variable settings, controls, failure accounting, comparisons and limitations. Explain the denominator of every rate. |
| Native gameplay | Exact game, host and mod build when known, what was observed, failed cases and stages still unverified. A successful offline fixture cannot certify gameplay. |
| Hypotheses and API gaps | What might explain the observation, competing explanations and the smallest discriminating check. Separate mapped names, callable interfaces and observed effects. |
| Recommendations and decisions | Identify proposals and open choices. Link explicit approval where it exists. Preserve the approval boundary between a design, a trial and a shipped implementation. |

Use an explicit “no evidence recorded” where necessary. For aggregate-only work, distinguish arithmetic checks from replay of the original experiment. Explain which inputs were withheld and what a public reader can reproduce.

## Public material and scripts

Publish only reviewed, authorized summaries. Exclude private paths, transcripts, credentials, personal data, game assets, confidential logs, save data, private overrides and raw catalogues. Check filenames, comments, fixture values and links as well as prose. Keep raw datasets and sensitive source material local.

Keep optional scripts and their sample inputs inside the topic folder. Document the interpreter, working directory, command, expected output and limitations. Prefer deterministic checks against small public aggregates. Do not connect research scripts to runtime imports, build steps, package manifests, installers or release workflows.

## Publication coordinator

1. Fetch the current `develop` tip. Inspect each proposed commit against its recorded base. Review content, provenance, privacy, checks and ownership. Apply only reviewed changes in sequence to an isolated integration worktree. Resolve register and shared documentation conflicts there. If the remote advances, reconcile the new tip before continuing.
2. Update the [register](README.md) with the topic link, assignment, source, status, key result, question and next action. Check references from other documentation, including historical entry links. Keep results for different builds and experiments distinct.
3. Stage the intended files before running `python -B docs/check_links.py` from the repository root. Review branch URLs separately. Check that all linked evidence is tracked, the tables and data files parse, the analysis commands work as described and the diff contains only authorized research and documentation. Compare the production tree against the integration base.
4. Push the verified history to `develop` without force. Verify the exact remote commit, GitHub CI and anonymous access to the register and topic files. Report the publication links, hashes and any outstanding work. Leave `main`, runtime, installation and releases untouched.
