# x

**One command to boot the Malus/Maluk system.**

License: GPL-3.0-only. See [LICENSE](LICENSE).

```sh
./x run
```

That downloads a prebuilt Maluk image from GitHub and boots it in QEMU with a
short shell demo — no Rust toolchain, no source tree, no pycdlib. If you just
want to look around, it prints `help`, `ls`, `cat /README`, `version`, `ps`
and `fork` automatically.

## Commands

| Command | What it does |
| :--- | :--- |
| `./x run` | Boot Maluk from a cached release image, auto-demo the shell |
| `./x console` | Boot with an interactive serial console (needs a real terminal) |
| `./x install` | Download/cache the images without booting |
| `./x info` | Show pinned versions, cache path and prerequisites |
| `./x clean` | Clear the image cache |

## Prerequisites

- `qemu-system-x86_64` — `brew install qemu` on macOS
- `curl` or `wget` — for image download
- `expect` — optional; used to auto-feed demo commands

## Configuration

| Variable | Default | Purpose |
| :--- | :--- | :--- |
| `X_MALUK_TAG` | `v0.1.0` | Pin a specific Maluk release |
| `XDG_CACHE_HOME` | `~/.cache` | Where to store cached images |

## The bigger picture

```
┌──────────────────────────────────────┐
│  x        quickstart / future manager│  ← this repo
├──────────────────────────────────────┤
│  Maluk    system layer / distribution│
├──────────────────────────────────────┤
│  Malus    kernel                      │
└──────────────────────────────────────┘
```

`x` starts as a one-command launcher. The entry point is intentionally simple
and will stay the same as it grows into a manager for the systems and projects
in this family.
