# nix-overlay

A Nixpkgs overlay with a few extra packages and patched or newer versions of
existing ones. GitHub Actions builds it for `x86_64-linux` and `aarch64-linux` and
publishes the results with [nix-cache-ghcr](https://github.com/rany-me/nix-cache-ghcr).

| Package | What differs from Nixpkgs |
|---|---|
| `amneziawg-go` | Fixes for stale virtio headers and wrong IPv6 destinations |
| `anope` | Packaged here, with systemd readiness and watchdog notifications |
| `bulwark` | Packaged here, with fonts from Nixpkgs instead of a download |
| `dnsmasq` | DNS answers renew the timeout of nftables set elements |
| `haproxy`, `samba`, `talloc`, `tevent` | Newer versions with security fixes |
| `hikvision-doorbell` | Packaged here: the Hikvision add-on without Home Assistant OS. Unfree |
| `lego` | No local DNS checks for `dns-persist-01` |
| `ppp-pppoe` | `ppp` with the `pppoe-padi-forever` and `pppoe-connect-timeout` options |
| `thelounge` | Dependencies updated for security fixes |
| `unrealircd` | Packaged here |
| `vaultwarden` | Packaged here, with its web vault as `vaultwarden.webvault` |

## Using it

```nix
{
  inputs = {
    nix-overlay.url = "github:rany-me/nix-overlay";
    # The cache only has what was built with this Nixpkgs.
    nixpkgs.follows = "nix-overlay/nixpkgs";
    nix-cache-ghcr = {
      url = "github:rany-me/nix-cache-ghcr";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
}
```

On NixOS, add the overlay and the cache:

```nix
{ inputs, ... }:
{
  imports = [ inputs.nix-cache-ghcr.nixosModules.default ];

  nixpkgs.overlays = [ inputs.nix-overlay.overlays.default ];

  services.nix-cache-ghcr = {
    enable = true;
    caches."rany-me/nix-overlay/nix-cache" = "rany-me-nix-overlay-1:U8U0Q6lDWEwTd0RHmg7eG8w3sGl4L8M2MwbAEmhiwmg=";
  };
}
```

To try one package without the overlay:

```sh
nix run github:rany-me/nix-overlay#lego -- --help
```

With another Nixpkgs the overlay still works, but packages are built locally.
`hikvision-doorbell` is always built locally, because its SDK is proprietary and is
not published to the cache. It also needs `allowUnfree`.

## Working here

`nix develop` brings `nil`, the formatter and
[`nix-patch-stack`](https://github.com/rany-me/nix-patch-stack), which edits the
patches in `pkgs/<name>/patches` and refreshes them after a flake update. They apply
in file name order, after Nixpkgs' own; name them `NNNN-description.patch`.

`nix fmt` formats, `nix flake check` checks the formatting. `git add` new files
first, or the flake does not see them. A package added to
[pkgs/default.nix](pkgs/default.nix) is built and cached without further setup. If
its licence forbids redistribution, add it to `exclude` in
[ci.yml](.github/workflows/ci.yml).
