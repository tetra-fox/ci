# devkit

The Nix toolchains, CI workflows and deploys all my repos share. Unversioned, and made for my repos only.

## Toolchain

| Area | Tool |
|---|---|
| Rust | each repo's `rust-toolchain.toml`, through rust-overlay |
| nixpkgs | nixos-unstable, pinned once here for every repo |
| Nix formatter | alejandra |
| Task runner | just, with `just ci` as each repo's gate |
| Action pins | third-party actions by commit hash, version in a comment; this repo at `main` |
| Dependency bumps | weekly dependabot, every PR but a semver major auto-merged after ci |
| Releases | a draft from each `v*` tag, published by hand |

## Flake

| Function | Description |
|---|---|
| `devkit.lib.systems` | x86_64-linux, aarch64-linux, aarch64-darwin |
| `devkit.lib.linux` | x86_64-linux, aarch64-linux |
| `devkit.lib.eachSystem systems f` | `f pkgs` per system, with rust-overlay |
| `devkit.lib.toolchain pkgs file` | the Rust a `rust-toolchain.toml` names |
| `devkit.lib.msrv pkgs cargoToml` | the Rust of the manifest's `rust-version` |
| `devkit.lib.nightly pkgs` | latest nightly with `rust-src`, for cargo-fuzz |
| `devkit.lib.mingw pkgs` | the environment an `x86_64-pc-windows-gnu` build compiles and links with |
| `devkit.lib.windowLibs pkgs` | the Vulkan and X11 library path for a window |
| `devkit.lib.web pkgs` | the Node, pnpm and just a site is built and deployed with |
| `devkit.lib.cuda pkgs` | the CUDA toolkit's packages, with their unfree license allowed |
| `devkit.formatter` | alejandra |

## Workflows

```yaml
uses: tetra-fox/devkit/.github/workflows/check.yml@main
```

| Workflow | Description | Inputs |
|---|---|---|
| `check.yml` | `just <recipe>` in a dev shell, as the check `<job> / ci`, with Nix, cargo and pnpm caches, and what the recipes wrote kept as an artifact | `recipe`, `runs-on`, `shell`, `env`, `timeout-minutes`, `cargo-workspaces`, `cache-path`, `pnpm`, `free-disk-space`, `artifact`, `artifact-path`, secret `ssh-private-key` |
| `release-check.yml` | tag against manifest version, `just ci`, `just publish-check` | `publish-check`, `env`, `timeout-minutes` |
| `rust-binaries.yml` | binaries for Linux, Windows and macOS, amd64 and arm64, plus universal macOS | `windows`, `linux-libc`, `features`, `apt-packages` |
| `nix-package.yml` | `just flake-check` on a runner per system, with the packages pushed to the cachix cache `CACHIX_CACHE_NAME` names | `runs-on`, `packages`, `timeout-minutes`, secret `cachix-auth-token` |
| `update.yml` | a recipe that updates, builds and commits, then a push of the commit and of the packages to the same cache | `recipe`, `packages`, `timeout-minutes`, secret `cachix-auth-token` |
| `plugin-bundles.yml` | VST3 and CLAP bundles, one zip per platform | `plugin` |
| `draft-release.yml` | draft GitHub release with generated notes | `files`, `artifacts` |
| `dependabot-merge.yml` | auto-merge for dependabot PRs but a semver major, and the branches of merged ones deleted | `delete-branches` |
| `dependabot-branches.yml` | deletes the branches of merged dependabot PRs, for a repo with its own merge | none |

## Actions

| Action | Description |
|---|---|
| `worker-deploy` | the repo's `just deploy` in its dev shell, logged in to Cloudflare; `api-token`, `recipe`, `shell`, `account-id` |
| `setup-nix` | Nix with flakes; `free-disk-space: "true"` clears the runner first, `ssh-private-key` loads a deploy key for a private flake input |
| `dependabot-metadata` | a dependabot PR's metadata, and `merge` set for every bump but a semver major |

## License

0BSD
