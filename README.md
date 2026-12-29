# libafl for z/OS (zopen community port)

[![Build](https://github.com/zopencommunity/libaflport/badge.svg)](https://github.com/zopencommunity/libaflport/actions/workflows/build.yml)

This port makes the [LibAFL](https://github.com/AFLplusplus/LibAFL)
advanced fuzzing library (v0.16.1) available on z/OS.

It provides:

- **`libafl-baby-fuzzer`** — the LibAFL `baby_fuzzer` demo, cross-compiled
  for s390x-ibm-zos and natively linked. It runs on z/OS: it fuzzes an
  in-process harness, grows its corpus via coverage feedback and detects
  crashes (verified end-to-end: it finds its own artificial bug).
- **Patched crate sources** in `share/rust-zos/libafl/` — downstream Rust
  ports can build their own fuzzers against LibAFL on z/OS via
  `[patch.crates-io]` (see `patches/README.md` for the list of required
  z/OS crate overlays and the serdeany manual-registration caveat).

## Building

Rust crates are cross-compiled on a LoP (Linux on Power) host with IBM's
s390x-ibm-zos rustc and linked natively on z/OS with clang++ (see
`buildenv`). Requires `lop-env.local` (see `lop-env.example`).

## Limitations

- `ctor`-based serdeany autoregistration does not work on z/OS (link
  sections are dropped by the GOFF direct-object link): fuzzers must
  register serdeany types manually (the demo shows how).
- QEMU/Frida/TinyInst/unicorn modes are not available (libafl_qemu,
  libafl_frida, ... compile but are untested/unsupported on z/OS).
