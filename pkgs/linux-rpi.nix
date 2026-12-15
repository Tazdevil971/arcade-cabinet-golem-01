# Raspberry Pi vendor kernel with the upstream `__u128` tools-header backport.
#
# Why this exists:
#
# Nixpkgs 26.11 builds glibc against Linux 7.3 kernel headers, where
# d4bf9e08d412 ("arm64: uapi: Use __u128 instead of __uint128_t in UAPI
# headers") made `asm/sigcontext.h` use the `__u128` typedef. glibc pulls that
# header in through <signal.h> -> <bits/sigcontext.h>.
#
# While building the kernel tree's own host programs (notably
# `tools/bpf/resolve_btfids`, needed to link vmlinux) the build passes
# `-I tools/include`, so the bundled `tools/include/linux/types.h` shadows the
# system `<linux/types.h>`. The 6.18.y vendor copy of that header has no
# 128-bit typedefs, so the build dies with:
#
#   error: unknown type name '__u128'
#   ... asm/sigcontext.h:81, included from bits/sigcontext.h:30
#
# Upstream fix: commit 10a47fb67340 ("tools: linux/types.h: Add 128-bit
# integer types for arm64 UAPI structures"), queued for the 6.18 stable
# series but not yet in the raspberrypi tree nixos-hardware pins.
#
# TEMPORARY: delete this file, patches/rpi-u128.patch and the
# `boot.kernelPackages` force in flake.nix once the pinned kernel includes it.
{
  callPackage,
  nixosHardware,
  # golem-01 is a Raspberry Pi 4.
  rpiVersion ? 4,
  ...
}@args:
let
  # The exact kernel expression from the pinned nixos-hardware input, so the
  # vendor defconfig, source revision, hash and patch list stay untouched.
  raspberryPiKernel = callPackage (nixosHardware + "/raspberry-pi/common/kernel.nix") (
    (builtins.removeAttrs args [ "nixosHardware" ]) // { inherit rpiVersion; }
  );
in
# Added as `postPatch` rather than as a `kernelPatches` entry: nixos-hardware
# hardcodes its own `kernelPatches` inside its `buildLinux` call, so appending
# there would mean keeping a copy of its list in sync. `args` (features,
# randstructSeed, kernelPatches, ...) is forwarded untouched so that NixOS's
# `boot.kernelPackages` -> `kernel.override` chain keeps evaluating.
raspberryPiKernel.overrideAttrs (old: {
  postPatch = (old.postPatch or "") + ''
    patch -p1 < ${../patches/rpi-u128.patch}
  '';
})
