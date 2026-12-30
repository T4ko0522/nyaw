{
  description = "nyaw VR overlay";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      nyaw = import ./nix/package.nix {
        inherit (pkgs) lib rustPlatform stdenv;

        nativeBuildInputs = with pkgs; [
          cmake
          makeBinaryWrapper
          pkg-config
          rustPlatform.bindgenHook
          unzip
        ];
        buildInputs = with pkgs; [
          alsa-lib
          aws-lc
          fcitx5
          fontconfig
          freetype
          libx11
          libxkbcommon
          openxr-loader
          pipewire
          vulkan-headers
          vulkan-loader
        ];

        runtimeLibraries = with pkgs; [
          libglvnd
          libx11
          libxcursor
          vulkan-loader
          wayland
        ];
        runtimeTools = with pkgs; [
          dbus
          fcitx5
          fontconfig
          xdg-utils
        ];

        steamAudio = {
          sdk = pkgs.fetchurl {
            url = "https://github.com/ValveSoftware/steam-audio/releases/download/v4.8.1/steamaudio_4.8.1.zip";
            hash = "sha256-Sgql7BF2848LCZOjfCJZ2ehvJ+ItXiT4PsTDy5odVEk=";
          };
          runtimeLibraries = [ pkgs.stdenv.cc.cc ];
        };
      };
    in
    {
      packages.${system} = {
        inherit nyaw;
        default = nyaw;
      };

      homeManagerModules.default = import ./nix/home-manager.nix { inherit nyaw; };
    };
}
