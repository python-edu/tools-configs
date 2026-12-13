# Flow Control — Science configuration

Target: v0.7.2-2240-g13fa7aff (terminal edition).

1. Install Flow separately using the course instructions.
2. Close Flow and extract the configuration archive.
3. Run `INSTALL.cmd` on Windows or `sh INSTALL.sh` on macOS and Linux.
4. If prompted, enter the absolute directory containing the installed `flow` executable (`flow.exe` on Windows).
5. Close the terminal application, open it again and run `flow --version`.

The installer sets the user PATH and EDITOR, backs up managed configuration files, and installs the Science profile. It does not install Flow, Python, ty or Ruff. On macOS and Linux it supports Bash and Zsh.

After Python and pipx are installed:

```text
pipx install ty
pipx install ruff
```

Restart Flow. The profile uses ty as its Python language server and Ruff as a separate command-line tool. F5/F8 inspect the saved file; F6/F7 edit the buffer without saving. Default mode is non-modal (`flow`); F4 changes input mode.

Linux installer tested. Windows and macOS require runtime verification.
