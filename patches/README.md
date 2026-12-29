# libafl z/OS patches

## patches/zos.patch

All source changes needed to cross-compile LibAFL 0.16.1 for
s390x-ibm-zos with IBM's cross rustc 1.86-nightly and link it natively
on z/OS. The patch contains:

### Feature gates (rustc 1.86-nightly gaps)

LibAFL 0.16.1 requires rustc 1.93; the IBM z/OS cross rustc is
1.86-nightly. `#![feature(...)]` gates are added to the top of every
workspace crate that needs them (built with `--ignore-rust-version`):

- `let_chains` (most crates)
- `slice_as_chunks`, `unsigned_is_multiple_of` (ll_mp, libafl_bolts, libafl)
- `integer_sign_cast`, `round_char_boundary`, `new_zeroed_alloc`,
  `anonymous_pipe`, `duration_constructors` (fast_rands, shmem_providers,
  libafl)

### core_affinity2: z/OS section

No CPU affinity API on z/OS: core count comes from
`sysconf(_SC_NPROCESSORS_ONLN)`; affinity operations report
"unsupported". (An unrelated `.map(CoreId)` was rewritten to
`.map(|i| CoreId(i))` for edition compatibility.)

### fast_rands

`core::hint::select_unpredictable` is not in rustc 1.86 core: replaced
with a plain `if/else` in `loaded_dice.rs`.

### baby_fuzzer (demo binary + cross-compile wiring)

- `tui_monitor` feature removed (no ratatui on z/OS),
- `lto = false` (the final link is the z/OS binder),
- `[patch.crates-io]` section pointing the z/OS crate overlays at
  `@RUST_OVERLAYS@` (rewritten at build time to the LoP user's
  `~/rust_overlays`),
- `zos_register_serdeany()` in `src/main.rs`: the `ctor`-based
  serdeany autoregistration does not run on z/OS (link-section
  constructors are dropped by the GOFF direct-object link), so all
  types that end up in the serdeany registry are registered manually
  before the state is created (MapFeedbackMetadata<u8>,
  SchedulerTestcaseMetadata, RetryCountRestartHelper,
  ExecutionCountRestartHelperMetadata).

## Crate overlays used on LoP (~/rust_overlays)

| Overlay | Why |
|---|---|
| `libc-zos` (existing) | z/OS libc bindings; errno accessor is `__errno()` (NOT `_Errno` — see below) |
| `backtrace-zos` (NEW) | no `_Unwind_*` on z/OS; empty-backtrace stub (`new_unresolved`, `frames`, `ip`) |
| `getrandom4-zos` (existing) | getrandom 0.4 has no z/OS backend |
| `nix-zos` (NEW) | nix 0.32 has no z/OS target: z/OS `mod consts` (from the AIX block), `errno_location` via `libc::__errno()`, UnixAddr sun_len init for z/OS, catch-all in `Errno::desc` match |
| `wide-zos` (NEW) | feature gates `unbounded_shifts, integer_sign_cast` |
| `typed-builder-zos`, `typed-builder-macro-zos` (NEW) | `let_chains` gate + no `select_unpredictable` |
| `fs2-zos` (NEW) | `let_chains` gate + z/OS `allocate` (ftruncate fallback) |
| `uuid-zos` (NEW) | const `eq_ignore_ascii_case` not stable on 1.86 → de-const the parsers |

### libc-zos additions (shared overlay, additive)

`AF_IPX=101`, `AF_BLUETOOTH=102`, `AF_ISDN=103`, `SO_TIMESTAMP=0x2000`,
`SIGINFO=60` — names referenced by nix that z/OS LE does not define
(values never occur at runtime).

**Important**: the z/OS LE errno accessor is `__errno()`. The overlay
previously declared `_Errno()` (AIX-style) which is NOT exported by
z/OS LE — the binder fails with `IEW2456E SYMBOL _Errno UNRESOLVED`.

## Build/link pipeline

Standard LoP cross-compile (see buildenv): cargo build for
s390x-ibm-zos on LoP → GOFF object collection (rlibs + rcgu.o, bitcode
via `llc -relocation-model=pic`) → direct-object link on z/OS with
clang++ + zoslib + the port's lop-support shims.
