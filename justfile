default:
    @just --list

lint:
    alejandra --check .
    actionlint

# the gate for every push; ci.yml runs it through check.yml
ci: lint
    nix flake check
