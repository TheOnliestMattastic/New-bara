# New-bara

A strictly-enforced bash pipeline to bootstrap a Nobara/Fedora Linux workstation. It reads plain text lists, installs dependencies via `dnf`, enables third-party repositories, and cleans up its own mess.

> ⚠️ **Precaution:** This project is for personal use. The associated configuration contains a highly opinionated, curated list of packages tailored exactly to my specific development and creative workflow. Running this script blindly will install my exact workstation footprint—including specific editors (`neovim`), terminal emulators (`wezterm`), and game engines (`godot`)—rather than a generic system setup. Modify the configuration files to suit your own needs before executing.

## The Core Files

*   **`install.sh`**: The main execution engine. It requires root privileges, sets up an exit trap for failure isolation, and enforces strict error boundaries (`set -euo pipefail`).
*   **`packages.txt`**: The curated personal package list. It spans terminal utilities (`fzf`, `yazi`), development applications (`lazygit`), network tools (`tailscale`), and creative software (`blender`, `godot`).
*   **`repos.txt`**: The third-party repository definition file. Currently configured to enable the `wezfurlong/wezterm-nightly` Copr repository.

## How to Run

Execute the script with `sudo` and pass your lists as arguments. The package list is required; the repository list is optional.

**Full Installation (Packages + Repositories):**
```bash
sudo ./install.sh packages.txt repos.txt
```

**Packages Only:**
```bash
sudo ./install.sh packages.txt
```

## What Happens Under the Hood?

1. **Safety Net Initialization**: The script registers an immediate `EXIT` trap. If a network drop or syntax error occurs mid-run, it logs the exit state and aborts without corrupting system tracking.
2. **Repository Setup**: If a repository file is provided, it scrubs the file of comments, trims whitespace, and loops through the entries to enable the specified Copr repositories.
3. **Package Syncing**: It parses the package list, cleans out human-readable comments, and passes the entire sanitized array to `dnf` in a single transaction to allow global dependency resolution.
4. **System Optimization**: Once the installation block returns a success code, the script automatically executes `dnf clean all` and `dnf autoremove -y` to purge leftover caches and trailing orphaned dependencies.

