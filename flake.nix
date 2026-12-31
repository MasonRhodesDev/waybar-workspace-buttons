{
  description = "Waybar CFFI workspace-buttons module for Hyprland";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
      version = builtins.head (
        builtins.match "project\\([^)]*[[:space:]]version: '([^']+)'.*" (builtins.readFile ./meson.build)
      );
      waybar-workspace-buttons =
        {
          lib,
          stdenv,
          meson,
          ninja,
          pkg-config,
          wayland-scanner,
          gtk3,
          gtk-layer-shell,
          wayland,
          wayland-protocols,
          jq,
        }:
        stdenv.mkDerivation {
          pname = "waybar-workspace-buttons";
          inherit version;

          src = lib.fileset.toSource {
            root = ./.;
            fileset = lib.fileset.unions [
              ./meson.build
              ./src
              ./include
              ./man
              ./README.md
              ./LICENSE
            ];
          };

          nativeBuildInputs = [
            meson
            ninja
            pkg-config
            wayland-scanner
          ];

          buildInputs = [
            gtk3
            gtk-layer-shell
            wayland
            wayland-protocols
          ];

          postPatch = ''
            substituteInPlace src/workspace_buttons.c \
              --replace-fail '| jq ' '| ${lib.getExe jq} '
          '';

          postInstall = ''
            install -Dm644 ../LICENSE $out/share/licenses/waybar-workspace-buttons/LICENSE
            install -Dm644 ../README.md $out/share/doc/waybar-workspace-buttons/README.md
          '';

          meta = {
            description = "Waybar CFFI workspace-buttons module for Hyprland (per-monitor filtering, special workspace indicators)";
            homepage = "https://github.com/MasonRhodesDev/waybar-workspace-buttons";
            license = lib.licenses.mit;
            platforms = lib.platforms.linux;
          };
        };
    in
    {
      overlays.default = final: _prev: {
        waybar-workspace-buttons = final.callPackage waybar-workspace-buttons { };
      };

      packages = forAllSystems (pkgs: {
        waybar-workspace-buttons = pkgs.callPackage waybar-workspace-buttons { };
        default = self.packages.${pkgs.stdenv.hostPlatform.system}.waybar-workspace-buttons;
      });

      checks = forAllSystems (pkgs: {
        waybar-workspace-buttons =
          self.packages.${pkgs.stdenv.hostPlatform.system}.waybar-workspace-buttons;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.waybar-workspace-buttons ];
          packages = [
            pkgs.jq
            pkgs.clang-tools
          ];
        };
      });

      formatter = forAllSystems (pkgs: pkgs.nixfmt);
    };
}
