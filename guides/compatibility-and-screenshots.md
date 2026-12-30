[prosperNG](../README.md) / [Guides](README.md) / Compatibility and screenshots

# Compatibility and screenshots

- [Screenshots](#screenshots)
- [Why no CPU emulation?](#why-no-cpu-emulation)
- [Status](#status)
- [Legal / ethical](#legal--ethical)

## Screenshots

Real retail PS5 titles running under prosper on Linux — direct, unmodified captures from the frontend
(no post-processing), retained at each title's native output resolution. Each reaches the milestone noted
in [Game compatibility](../COMPATIBILITY.md).

<p align="center">
  <img src="../assets/screenshots/messenger.webp" alt="The Messenger — first level gameplay"><br>
  <em><strong>The Messenger</strong> — first level, native 1920×1080</em>
</p>
<p align="center">
  <img src="../assets/screenshots/dead-cells.webp" alt="Dead Cells — Prisoners' Quarters gameplay"><br>
  <em><strong>Dead Cells</strong> — controllable Prisoners' Quarters</em>
</p>
<p align="center">
  <img src="../assets/screenshots/blasphemous2.webp" alt="Blasphemous 2 — first playable room"><br>
  <em><strong>Blasphemous 2</strong> — first playable room</em>
</p>
<p align="center">
  <img src="../assets/screenshots/evergate.webp" alt="Evergate — first tutorial room gameplay"><br>
  <em><strong>Evergate</strong> — first tutorial room</em>
</p>
<p align="center">
  <img src="../assets/screenshots/gris.webp" alt="GRIS — opening gameplay"><br>
  <em><strong>GRIS</strong> — opening gameplay, native 1920×1080</em>
</p>
<p align="center">
  <img src="../assets/screenshots/syberia-profile.webp" alt="Syberia: Remastered — profile menu with its full-width 3D scene restored; exposure remains incorrect"><br>
  <em><strong>Syberia: Remastered</strong> — profile menu and restored 3D scene, still overexposed, native 1920×1080</em>
</p>
<p align="center">
  <img src="../assets/screenshots/space-adventure-cobra.webp" alt="Space Adventure Cobra — tutorial combat"><br>
  <em><strong>Space Adventure Cobra — The Awakening</strong> — tutorial combat, native 1920×1080</em>
</p>
<p align="center">
  <img src="../assets/screenshots/blue-prince-hall.webp" alt="Blue Prince — Day One entrance hall"><br>
  <em><strong>Blue Prince</strong> — Day One entrance hall, native 1920×1080</em>
</p>
<p align="center">
  <img src="../assets/screenshots/terminator.webp" alt="Terminator 2D: NO FATE — attract-mode gameplay"><br>
  <em><strong>Terminator 2D: NO FATE</strong> — attract-mode gameplay</em>
</p>
<p align="center">
  <img src="../assets/screenshots/dragon-quest-vii-onboarding.webp" alt="Dragon Quest VII Reimagined — first-run System Settings 1/4 onboarding"><br>
  <em><strong>Dragon Quest VII Reimagined</strong> — first-run System Settings 1/4 onboarding, native 3840×2160</em>
</p>

> These illustrative screenshots are captures of prosper's own rendered output; the games' artwork remains
> the property of its respective owners. No game files, assets, keys, or data are redistributed in this
> repository — you must supply your own legally-obtained dump.

## Why no CPU emulation?

The PS5 is an x86-64 (AMD Zen 2) machine, so guest game code runs **natively** on any modern PC.
prosper is therefore shaped like Wine, not like an emulator. The engineering is:

- **Loading** Sony's `SELF`/`ELF` module format and linking multiple modules into one address space,
- **HLE** (high-level emulation) of the PS5 system libraries (`libkernel`, `libc`, `libSceAgc`,
  `libScePad`, `libSceSaveData`, `libSceNp`, the dialog/IME libraries, …) by thunking to the host's
  real facilities (libc, pthreads, `mmap`, `futex`, Vulkan, …),
- **ABI translation** where the guest's FreeBSD/SysV conventions differ from the host, and
- **Graphics translation:** PS5 **AGC** command streams → Vulkan, including a from-scratch
  **RDNA2 → SPIR-V shader recompiler** and the RDNA2 texture-tiling / block-compression decoders.

Because the PS5 and Steam Deck / AMD Linux machines share the same RDNA2 GPU family, Linux is the
natural primary target and the long-term dream is running on that hardware.

## Status

prosper boots **multiple real retail titles** from user-supplied, **unencrypted-segment** dumps. The
tested set spans multiple engines and exercises the loader, host-side OS/ABI layer, services, input,
audio, and graphics stack. See [Game compatibility](../COMPATIBILITY.md) for exact per-title progress.

**Boot & runtime (host-side OS / ABI / HLE):**
- ✅ Parses `SELF`/`ELF`, builds a relocatable image, resolves Sony **NID**-hashed imports, links the
  game's modules with a global export table + per-import HLE stubs, and runs the Sony CRT + C++ global
  constructors.
- ✅ Enough `libkernel`/`libc` for real memory management (virtual + direct + flexible memory, guard
  pages), threads (pthreads, TLS, mutexes/conds, event flags, semaphores, `sync_on_address` futex),
  scheduling, time, AIO + positioned file I/O (with `/app0` path translation), and locale/ctype.
- ✅ Boots several engine families into their running frame loop and real GPU submission — **Unity /
  IL2CPP** (loads the C# metadata, spins up the full IL2CPP GC + worker thread pool, drives Unity's
  `GfxDevice` bring-up), **Unreal Engine**, and Rockstar's **RAGE** — with several titles reaching
  interactive menus or gameplay.
- ✅ System services the game gates on: user/pad service, SaveData (real per-slot memory blocks),
  AvPlayer / AJM lifecycle, common dialogs + IME (with an optional real SDL3 dialog frontend), NP /
  online (honest signed-out), system-parameter (language) — implemented as faithful behaviors, not
  success-returning stubs.

**Graphics (AGC → Vulkan):**
- ✅ **AGC command frontend:** `sceAgcCreateShader` (relocates the embedded RDNA2 shader ELFs) and the
  submit path; a real submitted `Dcb` is decoded (→ PM4 packets) and folded into a GPU register-state,
  with GPU-completion (EOP) events and DMA/fence writes delivered on the guest's own timeline
  (regression-locked by tests).
- ✅ **RDNA2 → SPIR-V shader recompiler** (we recompile the GPU ISA, not emulate it): full scalar/
  vector ALU (float/int/bitwise/convert/compare/select/bitfield/pack), `SCC`, **divergent control
  flow** (EXEC-mask predication, `saveexec`/restore, `execz` if-then and loop exits), `SMEM`
  constant/descriptor loads, `MUBUF` vertex-fetch + load/store, `MIMG` `image_sample`/`_l`/`_lz`/
  `image_load`, `LDS` + barriers, `EXP` render-target/position/param exports, and `VINTRP`
  interpolation. Descriptors that spill into the **Extended User Data (EUD)** area are resolved. Every
  SPIR-V-emitting entry point declared in the graphics headers — the recompiler stages and the
  hand-assembled compute modules alike — is `spirv-val`-gated in CI by `tools/spv_validate`, which
  fails both when a module is invalid and when a new emitter is added without one. (The pre-baked
  glslang modules in `tests/` are fixtures, not emitters, and are covered by the Vulkan validation
  layer instead.)
- ✅ **Texture decode:** GFX10 `SW_4KB_S` / `SW_64KB_S` de-swizzle for all element sizes (1/2/4/8/16 B,
  derived from the authoritative addrlib table) plus BC1–BC7 and BC6H block decompression, honoring
  the T# format, `DST_SEL` channel swizzle, and the paired S# sampler (filter / wrap / anisotropy /
  LOD / border).
- ✅ **Frame spine → live renderer:** decoded register-state → `render_state` / `vk_translate` →
  `resolve_pipeline_state` → real `VkGraphicsPipeline`s, with topology, blend (incl. separate-alpha),
  depth, stencil, per-MRT color-write-mask, the game's real fast-clear color, and a render-to-texture
  cache for multi-pass composites — all driven from the decoded registers and pixel-verified.

**Frontend:** `prosper-app` is a windowed player (SDL3 window + Vulkan present + audio sink +
evdev/SDL3 controllers + real message/error/IME dialogs), sharing the same boot + render core as the
headless `boot_trace`.

Development is **agentic-first**: correctness is verified programmatically — a broad suite of
**self-checking tests** under `ctest` (including a headless Vulkan/llvmpipe harness that runs recompiled shaders and asserts
numeric/pixel results, and per-opcode round-trip disassembly checks), a **golden-image snapshot guard**
that boots a real title and pixel/content-asserts an exact frame, cross-platform CI (Linux +
Windows/MinGW), structured logs, and purpose-built tracing tooling — never by hand.

## Legal / ethical

- **No game files, keys, or copyrighted Sony code are included** in this repository, and none ever
  will be. You must supply your own legally-obtained dump.
- prosper only works with **unencrypted** module segments; it contains **no** console decryption
  keys and performs no circumvention of Sony's cryptography.
- Sony's library interfaces are reimplemented from published symbol/NID information, clean-room style,
  the way Wine reimplements Win32.
- This is an independent interoperability / preservation research project, not affiliated with or
  endorsed by Sony Interactive Entertainment.

[All guides](README.md) · [Back to prosperNG](../README.md)
