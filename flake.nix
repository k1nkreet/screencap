{
  description = "screencap - record the X11 screen with sound into a Telegram-friendly MP4";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.stdenvNoCC.mkDerivation {
          pname = "screencap";
          version = "0.1.0";

          src = ./screencap;
          dontUnpack = true;

          nativeBuildInputs = [ pkgs.makeWrapper ];
          buildInputs = [ pkgs.bash ];

          installPhase = ''
            runHook preInstall
            install -Dm755 $src $out/bin/screencap
            patchShebangs $out/bin/screencap
            wrapProgram $out/bin/screencap --prefix PATH : ${
              pkgs.lib.makeBinPath [
                pkgs.ffmpeg-full # plain ffmpeg is built without x11grab
                pkgs.xrandr
                pkgs.xclip
                pkgs.dunst # dunstify
                pkgs.coreutils
                pkgs.gawk
                pkgs.gnused
                pkgs.gnugrep
                pkgs.util-linux # setsid
              ]
            }
            runHook postInstall
          '';

          meta = {
            description = "Toggle screen + audio recording into a Telegram-friendly MP4";
            license = pkgs.lib.licenses.mit;
            mainProgram = "screencap";
            platforms = pkgs.lib.platforms.linux;
          };
        };
      });

      apps = forAllSystems (pkgs: {
        default = {
          type = "app";
          program = pkgs.lib.getExe self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      });

      overlays.default = final: prev: {
        screencap = self.packages.${final.stdenv.hostPlatform.system}.default;
      };
    };
}
