# Micro — course configuration

Install Micro 2.0.15 or a compatible later release before applying this configuration.

- Windows: extract the archive and run `INSTALL.cmd` (keep `INSTALL.ps1` beside it).
- macOS and Linux: open a terminal in the extracted directory and run `sh INSTALL.sh`.
- If prompted, enter the absolute directory containing the installed executable.
- Open a new terminal and run `micro -version`.

The installer sets the user PATH and EDITOR, applies the course configuration and backs up replaced files. It does not install Micro, Python, Jedi Language Server or Ruff. It downloads the pinned Micro LSP plugin v0.6.2 if missing (internet access required); existing plugins are preserved.

The original Micro Science settings, key bindings, theme and Python syntax rules are retained. The Linux installer uses the internal clipboard when no supported clipboard helper is available. The LSP client is disabled until Jedi is available; on macOS and Linux, rerun the installer after installing Jedi, or use `set lsp true` in the Micro command bar and restart. Windows LSP remains disabled by default because of the previously identified path/URI limitation. Ruff is required for F6/F7 and linting. This Micro profile has not been migrated to ty.

Test status: Linux configuration installer tested with a substitute executable and an existing plugin. Windows, macOS, the plugin download and real Micro integration require verification.
