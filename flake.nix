{
  description = "lunargen.com: the Lunargen website (Go, static files embedded)";

  inputs.nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAll = f: nixpkgs.lib.genAttrs systems (s: f nixpkgs.legacyPackages.${s});
    in
    {
      packages = forAll (pkgs: rec {
        lunargen = pkgs.buildGoModule {
          pname = "lunargen";
          version = self.shortRev or "dirty";
          src = self;
          vendorHash = null; # no dependencies
          env.CGO_ENABLED = 0;
          # go names it after the module (lunargen.com)
          postInstall = "mv $out/bin/lunargen.com $out/bin/lunargen";
          meta.mainProgram = "lunargen";
        };
        default = lunargen;
      });

      devShells = forAll (pkgs: {
        default = pkgs.mkShell { packages = [ pkgs.go ]; };
      });

      # services.lunargen: the site on plain HTTP at listen, for a proxy in
      # front (Super Matrix, Caddy) to give it TLS.
      nixosModules.default = { config, lib, pkgs, ... }:
        let cfg = config.services.lunargen;
        in {
          options.services.lunargen = {
            enable = lib.mkEnableOption "the Lunargen website";
            listen = lib.mkOption {
              type = lib.types.str;
              default = "127.0.0.1:9393";
              description = "Where it serves plain HTTP.";
            };
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
              description = "The lunargen package.";
            };
          };
          config = lib.mkIf cfg.enable {
            systemd.services.lunargen = {
              description = "Lunargen website";
              wantedBy = [ "multi-user.target" ];
              after = [ "network.target" ];
              environment.LUNARGEN_ADDR = cfg.listen;
              serviceConfig = {
                ExecStart = lib.getExe cfg.package;
                Restart = "on-failure";
                RestartSec = 2;
                DynamicUser = true;
                NoNewPrivileges = true;
                PrivateTmp = true;
                ProtectSystem = "strict";
                ProtectHome = true;
                CapabilityBoundingSet = "";
                RestrictAddressFamilies = [ "AF_INET" "AF_INET6" ];
              };
            };
          };
        };
    };
}
