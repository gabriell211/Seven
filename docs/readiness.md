# Seven 1.0 candidate readiness

The candidate is under validation. Use the [release criteria](1.0-gate.md)
and [evidence map](production-gate.md) to review a specific revision.
A successful individual workflow covers only its own checks.

## Reading the results

- **Foundation** rebuilds Seven-0 and Stage 2, compares the compiler images
  and exercises the bundled commands on Linux and Windows.
- **Production Readiness** checks the canonical grammar and source index,
  verifies every indexed file, runs conformance cases and checks diagnostics.
  Runtime rejection tests use valid Seven programs that assert the expected
  decoder error when run.
- **Self-Hosted Packages** builds the CLI, host, launcher and installer from
  separate dependency lists. The namespace tests check both input orders
  and require errors for ambiguous imports and duplicate declarations.
- **Self-Hosted Release** produces the MSI, Linux archive and VSIX. Confirm
  that the package verification job passed, including the independent Linux
  rebuild and checksum comparison.

Pull requests and manual runs produce test artifacts. Publication requires
the tagged revision, successful checks and resolution of release blockers.
Consult [enterprise readiness](enterprise-readiness.md) for additional
deployment controls such as signing and a software bill of materials.
