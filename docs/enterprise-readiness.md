# Seven Enterprise Readiness

## Candidate evaluation

Seven 1.0 is being validated on Linux x64 and Windows x64. Use the
[release criteria](1.0-gate.md) for the language and the additional controls
below when assessing a specific enterprise deployment.

## Baseline checks

Confirm the package SHA-256 and the source revision in `PROVENANCE`. Run
`seven --version` and `seven doctor` from outside the checkout. Then run
these commands in a local copy of the matching source revision.

```text
seven check examples/hello.sev
seven build examples/hello.sev hello.svbc
seven run examples/hello.sev
```

The example should print `Seven nasceu.` and exit successfully. Compare
the evidence from the [candidate workflows](readiness.md) with the
[stability contract](stability.md).

## Risk register

| Area | Evidence to review |
| --- | --- |
| Compiler | Bootstrap inputs, both fixed points, and reproducible Linux archive |
| Runtime | Platform coverage, malformed input checks and isolation for untrusted code |
| Standard library | Compatibility guarantees for every module used by the workload |
| Packages | Registry trust, offline cache behavior and package verification |
| Security | Signing, SBOM, advisory handling and incident response exercises |
| Tooling | Editor configuration, debugging, LSP and target compatibility |

Checksums are included with the candidate. The release workflow does not
currently produce signatures or an SBOM. The packaged VSIX provides syntax
highlighting and editor configuration. Evaluate preview tools separately.

## Enterprise Production Gate

An enterprise deployment requires all of the following evidence.

- The self-hosting chain passes deterministically.
- The official compiler runs `check`, `build`, `run`, `fmt`, `test` and `doc`.
- The conformance suite covers the frontend, runtime, packages, FFI, effects,
  memory and diagnostics for invalid input.
- Release artifacts are reproducible, checksum-verified and signed.
- The package installer verifies hashes and supports an offline cache.
- The team has exercised the security advisory process.
- A migration and compatibility policy covers language changes.
- CI blocks releases on verifier failures, editor issues and artifact integrity failures.
- The [market-readiness gates](market-readiness.md) pass for the claimed target markets.

## Pilot Guidance

For company pilots, keep Seven isolated from production secrets and production
systems. Use it for code review, specification study, local examples and
non-critical internal experiments until the production gate is complete.
