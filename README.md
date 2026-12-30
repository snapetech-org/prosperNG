<a id="prosper"></a>

<p align="center">
  <img src="assets/prosper-logo.png" alt="prosper" width="256">
</p>

# prosperNG

**A user-space PlayStation 5 → PC compatibility layer.** Think *Proton/Wine, but for PS5*: prosper
runs PS5 (Prospero) game binaries on Linux (primary) and Windows (secondary) by reimplementing the
console's OS, ABI, and GPU stack on the host — **not** by emulating a CPU.

> ⚠️ **Experimental research project.** It is not a general-purpose game runner yet. Tested retail
> titles currently reach different milestones and still expose substantial compatibility gaps. See
> [Game compatibility](COMPATIBILITY.md) for title-by-title results and known blockers.
Progress blog, newest first: [`BLOG.md`](BLOG.md).

[Compatibility](COMPATIBILITY.md) · [Screenshots](guides/compatibility-and-screenshots.md#screenshots) · [Linux build](guides/platform-notes-and-development.md#linux) · [Windows build](guides/platform-notes-and-development.md#windows-app) · [Progress](PROGRESS_TRACKER.md) · [All guides](guides/README.md)

## Check a title

Start with the [compatibility table](COMPATIBILITY.md). Compare the exact title and build with the milestone recorded there. A menu or an introductory screen can render even when gameplay, audio or saving still fails. Review the [progress tracker](PROGRESS_TRACKER.md) and [project log](BLOG.md) for recent changes.

![A frame captured by the prosper compatibility layer](assets/screenshots/messenger.webp)

[More captures and credits](guides/compatibility-and-screenshots.md#screenshots) · [Current status](guides/compatibility-and-screenshots.md#status) · [Project scope](guides/compatibility-and-screenshots.md#legal--ethical)

## Understand the implementation

The project implements console operating-system interfaces in user space and translates graphics work for the host. Linux is the primary development environment. Windows has separate core and application build paths. Check the [build prerequisites](guides/platform-notes-and-development.md#building) before choosing a target.

| Question | Read |
| --- | --- |
| What runs on the host CPU? | [Execution model](guides/compatibility-and-screenshots.md#why-no-cpu-emulation) |
| What can the graphics and audio paths do? | [Subsystem status](guides/compatibility-and-screenshots.md#status) |
| Where are the components? | [Source layout](guides/platform-notes-and-development.md#repository-layout) |
| How do I contribute? | [Contributor guide](CONTRIBUTING.md) and [licence](guides/platform-notes-and-development.md#license) |

The platform guides describe builds and artifacts for specific revisions. Check the release source and version before treating a download as current. For a compatibility report, include the project revision, operating system, GPU, driver and last reproducible milestone. Keep game files, keys and personal data out of reports.

## Guides

<a id="legal--ethical"></a><a id="screenshots"></a><a id="status"></a><a id="why-no-cpu-emulation"></a>

**[Compatibility and screenshots](guides/compatibility-and-screenshots.md)**

<a id="building"></a><a id="license"></a><a id="linux"></a><a id="linux-download-and-use"></a><a id="repository-layout"></a><a id="security-scanning"></a><a id="windows-app"></a><a id="windows-core"></a><a id="windows-download-and-use"></a>

**[Platform notes and development](guides/platform-notes-and-development.md)**

[Contribute](CONTRIBUTING.md) · [Issues](https://github.com/snapetech-org/prosperNG/issues)
