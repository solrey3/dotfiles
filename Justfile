# List recipes
default:
    @just --list

# Install packages and deploy the portable profile (shell, CLI, git, Neovim, AI)
portable:
    ./install.sh portable

# Install packages and deploy the full Hyprland desktop profile
desktop:
    ./install.sh desktop

# Re-deploy dotfiles only (after editing host.env or pulling changes)
link profile="portable":
    ./install.sh --no-packages {{profile}}

# Show what an install would do
plan profile="desktop":
    ./install.sh --dry-run {{profile}}

# Remove every link and generated file this repository created
unlink:
    ./install.sh --unlink

# Lint shell scripts
lint:
    tests/lint.sh

# Run the container test for one distro image (needs docker or podman)
test image="archlinux:latest" profile="portable":
    $(command -v podman || command -v docker) run --rm -v "$PWD:/src:ro" {{image}} /src/tests/container.sh {{profile}}
