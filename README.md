# ci

The reusable GitHub workflows and the Nix flake parts shared by tetra-fox's Rust repositories.

Each repository keeps its own `justfile`, `rust-toolchain.toml`, `rustfmt.toml` and
`.github/dependabot.yml`. This repository holds what is the same across them. A workflow here
runs a repository's `just` recipes and never names its tools, so a repository's gate stays in its
own `justfile`.

## Conventions a caller follows

- `just ci` is the gate. `check.yml` and `release-check.yml` run it in the flake's dev shell
- `just publish-check` packages the crate without uploading, for `release-check.yml` with
  `publish-check: true`
- The flake has a `default` dev shell with `just` in it
- `rust-toolchain.toml` names the Rust. The release workflows install it with rustup, outside Nix

## Workflows

Called by commit, with the version beside it:

```yaml
jobs:
  ci:
    uses: tetra-fox/ci/.github/workflows/check.yml@<commit> # v0.1.0
```

| Workflow | What it does | Inputs |
|---|---|---|
| `check.yml` | Runs `just <recipe>` in a dev shell. Its check is named `<caller job> / ci` | `recipe` (`ci`), `shell` (`default`), `env`, `timeout-minutes` (30) |
| `release-check.yml` | Checks that the tag names the manifest's version, then runs `just ci` and, if asked, `just publish-check` | `publish-check` (false), `env`, `timeout-minutes` (30) |
| `rust-binaries.yml` | Builds the package's binary for Linux, Windows and macOS on amd64 and arm64, plus a universal macOS binary. Outputs `name`, the binary's name | none |
| `plugin-bundles.yml` | Builds the `cargo xtask bundle` VST3 and CLAP bundles for Linux, Windows and universal macOS, zipped per platform. Outputs `artifact` | `plugin` |
| `draft-release.yml` | Drafts the tag's GitHub release with generated notes. A tag with a `-` is drafted as a prerelease | `files`, `artifacts` |
| `dependabot-merge.yml` | Turns on auto-merge for a dependabot cargo pull request | none |

`env` takes `KEY=VALUE` lines. A called workflow can't be granted more than its caller job is,
so a caller gives `draft-release.yml` `contents: write` and `dependabot-merge.yml`
`contents: write` and `pull-requests: write`.

`setup-nix` is an action for a repository's own workflows. It installs Nix with flakes and a token
for GitHub fetches, and with `free-disk-space: "true"` it clears the runner's preinstalled
toolchains first.

Publishing to crates.io stays in each repository's own `publish.yml`, since crates.io's trusted
publishing names the workflow file that publishes.

## Flake

A caller takes nixpkgs from this flake, so every repository builds on the nixpkgs pinned here:

```nix
{
  inputs.ci.url = "github:tetra-fox/ci";

  outputs = {ci, ...}: {
    devShells = ci.lib.eachSystem ci.lib.systems (pkgs: {
      default = pkgs.mkShell {
        packages = [(ci.lib.toolchain pkgs ./rust-toolchain.toml) pkgs.just];
      };
    });
    formatter = ci.formatter;
  };
}
```

| `ci.lib.` | Gives |
|---|---|
| `systems`, `linux` | Linux and macOS on arm64, Linux on amd64; Linux alone |
| `eachSystem systems f` | `f pkgs` for each system, with rust-overlay applied to `pkgs` |
| `toolchain pkgs file` | The toolchain a `rust-toolchain.toml` names |
| `msrv pkgs cargoToml` | The minimal toolchain of the manifest's `rust-version` |
| `nightly pkgs` | The latest nightly with `rust-src`, for cargo-fuzz |
| `mingw pkgs` | `{ packages; env; }` that link an `x86_64-pc-windows-gnu` build |
| `windowLibs pkgs` | The library path a window and its graphics load from |

`formatter` is alejandra.

## License

MIT or Apache-2.0, at your option.
