# Seven stability contract

This document defines which public surfaces are candidates for compatibility
guarantees in Seven 1.x and which remain preview or host-only while the 1.0
hardening gate is open.

## Stable native 1.0 surface

The following families are the native compatibility target for Windows x64 and
Linux x64:

- tagged primitive values, numeric arithmetic and comparisons;
- `Texto` size, equality, character access, contains, prefix and slicing;
- `Bytes` allocation, access, mutation and native binary file I/O;
- objects, lists and iterators required by the compiler/runtime;
- terminal output;
- text and binary filesystem I/O already covered by native CI;
- the AOT ELF64 and PE32+ formats;
- the SVBC contracts exercised by the self-hosting chain;
- TCP primitives `sys_tcp_escuta`, `sys_tcp_aceita`, `sys_tcp_le`,
  `sys_tcp_escreve` and `sys_tcp_fecha`, with Linux x64 and Windows x64
  AOT execution proofs and HTTP health E2E.

A stable syscall is never allowed to silently emulate success. If its native
implementation is unavailable, AOT compilation must fail explicitly with
`SV-NATIVE-SYSCALL` until the implementation lands.

## Preview / host-only surface

These surfaces may exist in the stdlib or hosted SVBC runtime but are not yet a
native 1.0 compatibility promise:

- hosted/virtual SVBC helper syscalls;
- dynamic-call helpers;
- browser/frontend helpers and rich Web serialization helpers;
- regex helpers not used by the native compiler path;
- databases, Redis, queues and message brokers;
- SMTP/IMAP;
- MQTT, SNMP, WebSocket and TLS helpers beyond the TCP gate;
- AI integrations;
- experimental crypto/telemetry helpers;
- ARM64.

Preview code must never be routed through a null-success native stub. When no
native lowering exists, the AOT compiler rejects it explicitly.

## Promotion rule

A preview family becomes stable only after:

1. a native implementation exists for every stable target it claims;
2. Linux/Windows execution proofs exist where applicable;
3. malformed/error paths are covered;
4. the public contract is documented;
5. the Seven 1.0 readiness gate is green for that surface.

## Series 1.x baseline

The compatibility baseline is the following set of files at the reviewed
1.0.0 release revision. The scope is limited to the stable surface above.
Examples of planned language features in design documents remain proposals.

| Contract | Versioned references |
| --- | --- |
| Syntax and modules | [Grammar](grammar.svbnf), [language](language.md), [namespace tests](../tests/compiler/type_namespaces.sh) |
| Types and effects | [Type system](type-system.md), [effects](effects.md), [conformance](../conformance) |
| Memory | [Memory model](memory-model.md), [byte access](../runtime/svbc/memory.sev) |
| Native x64 ABI | [Target definitions](../runtime/platform/native/target.sev), [calling and value conventions](../runtime/platform/native/x64.sev), [platform contracts](../runtime/platform/abi.sev) |
| SVBC v1 | [Binary layout and opcodes](bytecode.md), [decoder](../runtime/svbc/decoder.sev) |

The native entry point is a zero-argument `inicio`. The compiler emits ELF64
for Linux x64 and PE32+ for Windows x64. The internal calling convention
uses eight-byte slots. Immediate numbers use twice their numeric value and
bits use 0 or 2. Text and byte blocks carry type and length information.
External C/C++ linking and sharing runtime objects across independent builds
are outside this compatibility guarantee.

## Compatibility rule

After 1.0, incompatible changes to stable syntax, ABI, SVBC or stable runtime
contracts require an explicit migration policy or a future major release.

Refs #36
Refs #39
