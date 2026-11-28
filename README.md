# ci

The CI workflows and Nix flake parts my Rust repos share.

## What I use

| What | Choice |
|---|---|
| Rust | whatever each repo's `rust-toolchain.toml` says, through rust-overlay |
| nixpkgs | nixos-unstable, pinned once here so every repo gets the same one |
| Nix formatter | alejandra |
| Task runner | just. `just ci` is the gate in every repo |
| Action pins | by commit, with the version in a comment |
| Dependency bumps | dependabot weekly. I let cargo PRs auto-merge after ci, everything else I review |
| Releases | a `v*` tag makes a draft, and I publish it by hand |

## Flake (`ci.lib`)

| Name | Gives |
|---|---|
| `systems` | x86_64-linux, aarch64-linux, aarch64-darwin |
| `linux` | x86_64-linux, aarch64-linux |
| `eachSystem systems f` | `f pkgs` per system, with rust-overlay |
| `toolchain pkgs file` | the Rust a `rust-toolchain.toml` names |
| `msrv pkgs cargoToml` | the Rust of the manifest's `rust-version` |
| `nightly pkgs` | latest nightly with `rust-src`, for cargo-fuzz |
| `mingw pkgs` | `{ packages; env; }` for an `x86_64-pc-windows-gnu` build |
| `windowLibs pkgs` | the vulkan and X11 library path a window needs |
| `formatter` | alejandra |

## Workflows

I call them as `uses: tetra-fox/ci/.github/workflows/<name>.yml@<commit> # <version>`.

| Workflow | Does | Inputs |
|---|---|---|
| `check.yml` | `just <recipe>` in a dev shell, check named `<job> / ci` | `recipe`, `shell`, `env`, `timeout-minutes` |
| `release-check.yml` | tag matches version, `just ci`, `just publish-check` | `publish-check`, `env`, `timeout-minutes` |
| `rust-binaries.yml` | binaries for Linux, Windows, macOS on amd64 and arm64, plus universal macOS | none |
| `plugin-bundles.yml` | VST3 and CLAP bundles, one zip per platform | `plugin` |
| `draft-release.yml` | draft GitHub release with generated notes | `files`, `artifacts` |
| `dependabot-merge.yml` | auto-merge for dependabot cargo PRs | none |

| Action | Does |
|---|---|
| `setup-nix` | installs Nix, `free-disk-space: "true"` clears the runner first |

## License

0BSD
