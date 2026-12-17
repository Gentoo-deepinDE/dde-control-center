# dde-control-center packaging source snapshot

This repository is not the upstream `dde-control-center` project.  It is
the build-ready source snapshot shared by the Gentoo DDE overlay and the
Ubuntu `ubuntu-deepinde` PPA.

- Upstream: https://github.com/linuxdeepin/dde-control-center
- Version: 6.3.1
- The overlay patch series is already merged:
  - Wobbly windows switch (X11 KWin effect);
  - fourth dock mode matching dde-shell's three-island layout;
  - Treeland/Wayland, system information and eye-comfort fixes;
  - the Qt 6.10/6.12 build fixes;
  - Treeland font-state, close-shatter, window-effect switches and avoidance controls.

Patches are maintained in
https://github.com/Gentoo-deepinDE/dde-overlay
(`dde-base/dde-control-center/files/`) and must stay rebased for each
release.  The overlay and the Ubuntu package pull this repository's tag
directly; they do not apply the patch series at build time.

Ubuntu packaging: https://github.com/Gentoo-deepinDE/ubuntu-dde
