[prosperNG](../README.md) / [Guides](README.md) / Platform notes and development

# Platform notes and development

- [Building](#building)
- [Windows download and use](#windows-download-and-use)
- [Linux download and use](#linux-download-and-use)
- [Repository layout](#repository-layout)
- [License](#license)
- [Security scanning](#security-scanning)

## Building

### Linux

Requires a C++20 compiler, CMake, and Ninja. A Vulkan loader is needed for the graphics tests
(the CI/headless path uses the `llvmpipe` software ICD). `spirv-tools` provides `spirv-val`, which
the `spv_validate` test requires — it is the strict SPIR-V validation gate and fails rather than
skipping when the validator is missing. The native AvPlayer backend uses FFmpeg for MP4
demux/audio conversion and VA-API for hardware video decode. On Ubuntu/Debian:

```sh
sudo apt install ninja-build pkg-config libvulkan-dev libavformat-dev libavcodec-dev \
  libavutil-dev libswresample-dev libswscale-dev libva-dev spirv-tools
```

```sh
cd prosper
cmake -G Ninja -B build-linux
cmake --build build-linux
ctest --test-dir build-linux --no-tests=error  # unit + boot + Vulkan-execution tests
```

Add `-DPROSPER_APP=ON -DPROSPER_AUDIO_SDL3=ON -DPROSPER_PAD_SDL3=ON` to build the windowed frontend
with audio and controller support. CMake fetches SDL3 when it is not installed. Video source-open
requires a working VA-API render device by default; select a non-default node with
`PROSPER_AVP_VAAPI_DEVICE=/dev/dri/renderD129`. `PROSPER_AVP_ALLOW_SOFTWARE=1` is an explicit
diagnostic fallback, not normal playback behavior.

### Windows core

The supported Windows toolchain is 64-bit MinGW-w64 UCRT. In an MSYS2 UCRT64 shell:

```sh
pacman -S --needed git mingw-w64-ucrt-x86_64-gcc \
  mingw-w64-ucrt-x86_64-cmake mingw-w64-ucrt-x86_64-ninja \
  mingw-w64-ucrt-x86_64-spirv-tools
cmake -S prosper -B prosper/build-windows-core -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DCMAKE_DISABLE_FIND_PACKAGE_Vulkan=TRUE
cmake --build prosper/build-windows-core
ctest --test-dir prosper/build-windows-core --output-on-failure --no-tests=error
```

This builds and tests the headless core without SDL or Vulkan. GitHub Actions runs the same UCRT64
path on every push and pull request.

### Windows app

Install the Vulkan development packages in the same UCRT64 shell, then enable the app and its SDL3
backends:

```sh
pacman -S --needed mingw-w64-ucrt-x86_64-vulkan-headers \
  mingw-w64-ucrt-x86_64-vulkan-loader
cmake -S prosper -B prosper/build-windows-app -G Ninja \
  -DCMAKE_BUILD_TYPE=RelWithDebInfo -DPROSPER_APP=ON \
  -DPROSPER_AUDIO_SDL3=ON -DPROSPER_PAD_SDL3=ON
cmake --build prosper/build-windows-app --target prosper-app
./prosper/build-windows-app/prosper-app.exe --test-pattern --frames 120
```

From native PowerShell, the repository launcher supports WinLibs or MSYS2 MinGW plus an installed
Vulkan SDK and performs configure, build, and launch in one command:

```powershell
.\prosper\scripts\run-windows.ps1 .\PPSA24651-app0
```

The detailed native build, screenshot, and diagnostic recipe is in
[`WINDOWS_PORT_HANDOFF.md`](../prosper/docs/WINDOWS_PORT_HANDOFF.md).

## Windows download and use

A `v*` tag publishes `prosper-windows-x64.zip` and its `.sha256` on the repository's
[GitHub Releases page](https://github.com/mattias800/prosper/releases). The archive contains
`prosper-app.exe`, a one-command PowerShell launcher, and its usage guide; it never contains games,
firmware, or keys.

After extracting the archive, launch an unpacked `app0` directory:

```powershell
./start-prosper.ps1 'D:/PS5/PPSA24651-app0'
```

There is no game-picker or settings UI yet. The launcher supplies the required guest environment,
creates local save data, and enables the Vulkan window, audio, physical controller, and keyboard
overlay. Use `./start-prosper.ps1 -TestPattern -Frames 120` to test the frontend without a game.
See [`WINDOWS_RELEASE.md`](../prosper/docs/WINDOWS_RELEASE.md) for requirements, direct-executable use,
save-data selection, the complete keyboard mapping, recordings, and troubleshooting.

## Linux download and use

A `v*` tag publishes `prosper-linux-x86_64.AppImage` and `prosper-linux-x86_64.tar.gz`, each with a
`.sha256`, on the same [GitHub Releases page](https://github.com/mattias800/prosper/releases). Take the
AppImage for normal desktop use and the tarball when the AppImage runtime cannot start (it needs
FUSE). Like the Windows archive, neither contains games, firmware, or keys.

```bash
chmod +x prosper-linux-x86_64.AppImage
PROSPER_GUEST_ARGS=-force-gfx-direct \
  ./prosper-linux-x86_64.AppImage --dump ~/ps5/PPSA24651-app0
```

The tarball ships `start-prosper.sh`, the counterpart of the Windows launcher, which supplies that
environment for you:

```bash
tar -xzf prosper-linux-x86_64.tar.gz && cd prosper-linux-x86_64
./start-prosper.sh ~/ps5/PPSA24651-app0
```

FFmpeg, libva and the Vulkan loader travel inside the archive because their sonames differ on every
distribution; SDL3 is statically linked. What you must supply is **glibc 2.39 or newer** and your
GPU's Vulkan driver — no archive can carry either. `./prosper-linux-x86_64.AppImage --list-games --games-dir ~/ps5` prints
the titles it can see and exits without opening a window, which is the quickest way to confirm a
download runs. See [`LINUX_RELEASE.md`](../prosper/docs/LINUX_RELEASE.md) for the full requirements,
keyboard mapping, recordings, and troubleshooting, and
[`prosper/packaging/linux/`](../prosper/packaging/linux/README.md) for how the archives are built.

## Repository layout

```
prosper/
  src/self/       SELF/ELF parsing → relocatable module image
  src/loader/     multi-module linker + global export table
  src/hle/        HLE of Sony libraries (libc, libkernel, AGC/graphics, services), NID hashing
  src/host/       host execution: per-platform image mapping, ABI stubs, fault handling
  src/gpu/        AGC→Vulkan: PM4 decode, command processor, render state, vk_translate,
                  texture tiling + BC decode, and the RDNA2→SPIR-V shader recompiler
  frontends/      shared boot+render core, the windowed prosper-app, SDL3 audio/dialog, controllers
  tools/          boot_trace, self_dump, shader_histo, snapshot (golden-image guard), spv_validate, …
  tests/          unit + boot + Vulkan-execution tests (run under ctest)
  docs/           ARCHITECTURE, ROADMAP, GRAPHICS, RENDER_LOOP, VERIFICATION, and per-frontier logs
```

The July 2026 renderer profiling results, correctness constraints, rejected experiments, and next
architecture step are recorded in
[`RENDERER_PERFORMANCE_2026_07.md`](../prosper/docs/RENDERER_PERFORMANCE_2026_07.md).

## License

This checkout has no top-level licence file. Review the terms for each bundled dependency separately. Game files, assets, keys, and Sony SDK symbols are the property of
their respective owners and are not redistributed here; the documentation screenshots are captures of
prosper's own rendered output, shown for illustration.

## Security scanning

Run `./prosper/scripts/security-scan-local.sh` for local Semgrep Community Edition and applicable Trivy scans. The public Semgrep CI job runs alongside the existing CodeQL workflow. See [security-scanning.md](../prosper/docs/security-scanning.md) for offline setup and updates; run `./prosper/scripts/install-security-hooks.sh` once to enable the staged Semgrep hook.

[All guides](README.md) · [Back to prosperNG](../README.md)
