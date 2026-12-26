# Building and Running Ghostty on NetBSD

This document covers building and running Ghostty on **NetBSD 11** using **Zig 0.16** (the latest version available in NetBSD `pkgsrc` stable).

## Prerequisites

### 1. System & `pkgsrc` Dependencies
Install the required build tools and GTK4/X11 dependencies from `pkgsrc` (alongside the base X11 sets in `/usr/X11R7`):

* `lang/zig` (Zig 0.16)
* `devel/pkgconf`
* `x11/gtk4`
* `graphics/libadwaita`
* `fonts/fontconfig`
* `devel/ncurses` (provides `infocmp` and `tic` used by `build.sh`)
* `devel/blueprint-compiler` *(Note: version check is bypassed in `src/apprt/gtk/build/blueprint.zig`)*
* `misc/xdg-utils` (optional, for `xdg-open` URL handling)

### 2. Clone Both Repositories Side-by-Side
`build.zig.zon` points `.libxev` to a sibling directory (`../libxev`) rather than fetching upstream over HTTPS. Clone both [`voidscratchbite/ghostty`](https://github.com/voidscratchbite/ghostty) and [`voidscratchbite/libxev`](https://github.com/voidscratchbite/libxev) (which adds NetBSD `pipe2` `AsyncPipe` support) into the same parent directory, such as `~/Projects`:

```sh
mkdir -p ~/Projects
cd ~/Projects
git clone -b netbsd_build https://github.com/voidscratchbite/ghostty
git clone -b netbsd_build https://github.com/voidscratchbite/libxev
```

*(Both repositories set `netbsd_build` as their default branch, so `git clone` without `-b` will also check out `netbsd_build` automatically.)*

Your directory layout should look like this:

```text
~/Projects/
├── ghostty/   (checked out to the netbsd_build branch)
└── libxev/    (checked out to the netbsd_build branch)
```

## Building & Installing

1. **Enter the `ghostty` repository (and verify you are on `netbsd_build`):**

```sh
cd ~/Projects/ghostty
git checkout netbsd_build
```

2. **Run the build script:**

```sh
./build.sh
```

### What `build.sh` Does
* **Compiles Ghostty** with `-Doptimize=ReleaseFast`, targeting the GTK4 X11 backend (`-Dapp-runtime=gtk -Dgtk-x11=true -Dgtk-wayland=false`) and linking against `/usr/pkg` and `/usr/X11R7`.
* **Installs the binary and resources** under `~/.local` (`~/.local/bin/ghostty` and `~/.local/share/ghostty`).
* **Merges `pkgsrc` and Ghostty terminfo entries** into `~/.local/share/terminfo` using `infocmp` and `tic -x` so `xterm-ghostty` works alongside existing `pkgsrc` terminal definitions.

## Running Ghostty

Because Ghostty is installed into `~/.local` and uses GTK4 on X11, launch it with `GTK_THEME`, `GSK_RENDERER`, and `GHOSTTY_RESOURCES_DIR` set:

```sh
GTK_THEME=Adwaita GSK_RENDERER=cairo GHOSTTY_RESOURCES_DIR="$HOME/.local/share/ghostty" "$HOME/.local/bin/ghostty" "$@"
```

You can save this as a wrapper script (for example, `~/bin/ghostty` if `~/bin` precedes `~/.local/bin` in your `PATH`):

```sh
#!/bin/sh
exec env \
  GTK_THEME=Adwaita \
  GSK_RENDERER=cairo \
  GHOSTTY_RESOURCES_DIR="$HOME/.local/share/ghostty" \
  "$HOME/.local/bin/ghostty" "$@"
```

### Why These Environment Variables Are Needed
* **`GTK_THEME=Adwaita`:** Ensures consistent GTK4 widget styling when running outside a full GNOME session.
* **`GSK_RENDERER=cairo`:** Avoids GTK4 OpenGL/Vulkan shader crashes on NetBSD X11 setups.
* **`GHOSTTY_RESOURCES_DIR="\$HOME/.local/share/ghostty"`:** Points Ghostty to its installed shell integration scripts, themes, and resources inside `~/.local/share/ghostty`.

## Summary of NetBSD Port Changes

* **Position-Independent Code (`-fPIC`):** Enabled `-fPIC` across bundled C/C++ dependencies (`dcimgui`, `fontconfig`, `freetype`, `glslang`, `harfbuzz`, `highway`, `libpng`, `libxml2`, `oniguruma`, `simdutf`, `spirv-cross`, `zlib`, and `SharedDeps.zig`) for `.netbsd` targets.
* **System Libraries & Headers:** Linked `/usr/lib/librt.so` in `GhosttyExe.zig` (for `shm_open`) and included `<util.h>` / `<termios.h>` / `<sys/ioctl.h>` in `src/pty.c` for NetBSD `openpty`.
* **OS & PTY Platform Branches:** Added `.netbsd` handling for `dup2` file descriptor setup (`src/Command.zig`), `realPathFd` (`src/lib/tinyio/posix.zig`), XKB keycode mapping (`src/input/keycodes.zig`), home directory resolution (`src/os/homedir.zig`), `xdg-open` fallback (`src/os/open.zig`), and omitted Linux-specific `IUTF8` termios flag (`src/pty.zig`).
* **Build Script Workarounds:** Disabled the `blueprint-compiler` minimum version gate (`src/apprt/gtk/build/blueprint.zig`) and skipped a conflicting resource copy step in `src/build/GhosttyResources.zig`.

## Known Caveats

* **Mesa `llvmpipe` Crashes:** If OpenGL/Mesa still triggers `llvmpipe` JIT crashes on your hardware, prepend `GALLIUM_DRIVER=softpipe` to the launch command.
* **Base System `vi` / `ksh` Terminfo:** NetBSD base utilities link against `libterminfo` (`.cdb` format) rather than `pkgsrc` ncurses (`~/.local/share/terminfo`). If `/usr/bin/vi` complains about `xterm-ghostty`, either compile a `.cdb` entry with NetBSD's `tic` or run with `TERM=xterm-256color`.
* **Minor Branch Cleanup:** In `src/os/desktop.zig` line 44, `.linux, .freebsd, .linux` contains a duplicate `.linux` tag that can be updated to `.linux, .freebsd, .netbsd`.

