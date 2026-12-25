final: prev:
let
  # Attribute names must not depend on final.
  inherit (prev) lib;
  patchesIn = dir: map (name: dir + "/${name}") (builtins.attrNames (builtins.readDir dir));
  # overrideAttrs keeps the upstream .override.
  patched =
    name: extra: upstream:
    upstream.overrideAttrs (
      old: { patches = (old.patches or [ ]) ++ patchesIn (./. + "/${name}/patches"); } // extra
    );
in
{
  anope = final.callPackage ./anope { };
  bulwark = final.callPackage ./bulwark { };
  hikvision-doorbell = final.callPackage ./hikvision-doorbell { };
  thelounge = final.callPackage ./thelounge { };
  unrealircd = final.callPackage ./unrealircd { };

  ppp-pppoe = patched "ppp" { } prev.ppp;

  # Security updates not yet in the pinned nixpkgs. Samba 4.25.4 refuses to
  # configure against the pin's older talloc and tevent.
  talloc = prev.talloc.overrideAttrs {
    version = "2.6.0";
    src = prev.fetchurl {
      url = "mirror://samba/talloc/talloc-2.6.0.tar.gz";
      hash = "sha256-JuTPqvN++SS0UwefzAjvXethLK9lebEf4p6+3W9g2T0=";
    };
  };
  tevent = prev.tevent.overrideAttrs {
    version = "0.17.4";
    src = prev.fetchurl {
      url = "mirror://samba/tevent/tevent-0.17.4.tar.gz";
      hash = "sha256-/+Xv8Ewm+6T3EJQmNaTlIPkADJbPGtDHyrFqUW2TyFI=";
    };
  };
  samba = prev.samba.overrideAttrs {
    version = "4.25.4";
    src = prev.fetchurl {
      url = "https://download.samba.org/pub/samba/stable/samba-4.25.4.tar.gz";
      hash = "sha256-Gp5FRRAOQS5UBIeWieB76Nne0rlnV0WYTb4RXsPmE1U=";
    };
  };
  haproxy = prev.haproxy.overrideAttrs (_old: {
    version = "3.5.1";
    src = prev.fetchurl {
      url = "https://www.haproxy.org/download/3.5/src/haproxy-3.5.1.tar.gz";
      hash = "sha256-o5E9gC42Tf5r59TM6ktSlgFntacGCTOiYrkEs5JC7J8=";
    };
  });
  vaultwarden = final.callPackage ./vaultwarden { };

  lego = prev.lego.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ patchesIn ./lego/patches;
  });
}
// lib.genAttrs [
  "amneziawg-go"
  "dnsmasq"
] (name: patched name { } prev.${name})
