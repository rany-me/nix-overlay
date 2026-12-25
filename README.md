# nix-overlay

A Nixpkgs overlay with extra packages and patched or newer versions of existing ones,
all defined in [pkgs](pkgs). GitHub Actions builds it and publishes the results with
[nix-cache-ghcr](https://github.com/rany-me/nix-cache-ghcr).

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

With another Nixpkgs the overlay still works, but packages are built locally. Unfree
packages need `allowUnfree`, and those that may not be redistributed are always built
locally.

## Working here

`nix develop` brings
[`nix-patch-stack`](https://github.com/rany-me/nix-patch-stack), which edits the
patches in `pkgs/<name>/patches` and refreshes them after a flake update. They apply
in file name order, after Nixpkgs' own; name them `NNNN-description.patch`.

`nix fmt` formats; `nix flake check` checks the formatting. `git add` new files
first, or the flake does not see them. A package added to
[pkgs/default.nix](pkgs/default.nix) is built and cached without further setup. If
its licence forbids redistribution, add it to `exclude` in
[ci.yml](.github/workflows/ci.yml).
