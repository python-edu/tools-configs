# Helix Science configuration

Install Helix first. This package configures an existing installation; it does not install Helix, Python, ty or Ruff. Use the course-approved editor version. Compatibility with future official releases must be checked separately.

## Windows

- Extract the complete archive. If Windows blocks the downloaded scripts, unblock the trusted ZIP in its Properties before extracting it again.
- Double-click `INSTALL.cmd` (keep `INSTALL.ps1` next to it).
- If requested, enter the directory containing the installed `hx.exe`.
- Close the terminal application and open it again.

## macOS and Linux

Open a terminal in the extracted directory and run:

```sh
sh INSTALL.sh
```

If requested, enter the absolute directory containing `hx`. Open a new terminal. Bash and Zsh are supported.

## Verify

```text
hx --version
hx --health python
```

The installer sets the user PATH and EDITOR, copies the course configuration and saves previous managed configuration files in a backup directory. No administrator rights are needed. Missing Python tools are expected until they are installed during the Python course.
