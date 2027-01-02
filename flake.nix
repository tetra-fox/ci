{
  description = "Dev shell parts and the formatter shared by tetra-fox's Rust repositories";

  inputs = {
    nixpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    nixpkgs,
    rust-overlay,
    ...
  }: let
    inherit (nixpkgs) lib;
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    pkgsFor = system:
      import nixpkgs {
        inherit system;
        overlays = [rust-overlay.overlays.default];
      };
    eachSystem = systems: f: lib.genAttrs systems (system: f (pkgsFor system));
  in {
    lib = {
      inherit systems eachSystem;
      linux = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      # the toolchain a rust-toolchain.toml names
      toolchain = pkgs: file: pkgs.rust-bin.fromRustupToolchainFile file;

      # the oldest Rust a manifest's rust-version promises, which rust-overlay names in full
      msrv = pkgs: cargoToml: let
        version = (lib.importTOML cargoToml).package.rust-version;
      in
        pkgs.rust-bin.stable.${
          if lib.length (lib.splitString "." version) == 2
          then "${version}.0"
          else version
        }.minimal;

      # cargo-fuzz builds with -Zsanitizer, which only nightly accepts
      nightly = pkgs:
        pkgs.rust-bin.selectLatestNightlyWith (
          toolchain: toolchain.minimal.override {extensions = ["rust-src"];}
        );

      # the environment an x86_64-pc-windows-gnu build compiles and links with. the compiler is
      # named by path, since in a shell's packages its setup hook makes it the shell's CC and
      # native C builds then compile against mingw's headers
      mingw = pkgs: let
        cross = pkgs.pkgsCross.mingw-msvcrt-x86_64;
        bin = "${cross.stdenv.cc}/bin/x86_64-w64-mingw32";
      in {
        CARGO_TARGET_X86_64_PC_WINDOWS_GNU_LINKER = "${bin}-gcc";
        # rust's std for this target links libpthread, which the mingw compiler does not ship
        CARGO_TARGET_X86_64_PC_WINDOWS_GNU_RUSTFLAGS = "-L native=${cross.windows.pthreads}/lib";
        # what cc-rs builds a dependency's C with for this target
        CC_x86_64_pc_windows_gnu = "${bin}-gcc";
        CXX_x86_64_pc_windows_gnu = "${bin}-g++";
        AR_x86_64_pc_windows_gnu = "${bin}-ar";
        # replaces the shell's host bindgen args, whose glibc headers make int64_t a long, which
        # is 4 bytes on windows
        BINDGEN_EXTRA_CLANG_ARGS_x86_64_pc_windows_gnu = "-nostdlibinc -idirafter ${lib.getDev cross.windows.mingw_w64}/include";
      };

      # a window and its graphics are loaded by name when it opens, so these go on LD_LIBRARY_PATH
      windowLibs = pkgs:
        lib.makeLibraryPath (with pkgs; [
          vulkan-loader
          libx11
          libxcb
          libxkbcommon
        ]);

      # what every site is built and deployed with. pnpm runs the version a package.json's
      # packageManager names
      web = pkgs: [
        pkgs.just
        pkgs.nodejs_26
        pkgs.pnpm
      ];

      # the CUDA toolkit is unfree, so it comes from a nixpkgs that allows that, and nothing else
      # in a shell does
      cuda = pkgs:
        (import nixpkgs {
          inherit (pkgs.stdenv.hostPlatform) system;
          config.allowUnfree = true;
        }).cudaPackages;
    };

    devShells = eachSystem systems (pkgs: {
      default = pkgs.mkShell {
        packages = with pkgs; [
          actionlint
          alejandra
          just
          git
        ];
      };
    });

    formatter = eachSystem systems (pkgs: pkgs.alejandra);
  };
}
