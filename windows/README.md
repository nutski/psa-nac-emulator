# On Windows 11

The emulator runs ARM Linux programs in Linux sandboxes: there is no native Windows build. `nac-emu.cmd` puts it in a WSL 2 distribution of its own (Arch Linux, the system it is tested on) and passes commands to it. The windows open on the Windows desktop through WSLg. Your other WSL distributions are not touched.

## Install

Needed: Windows 11, WSL 2 (`wsl --install --no-distribution` in an administrator PowerShell, then restart), 20 GB free on the disk that will hold the distribution, and Git.

```powershell
git clone https://github.com/nutski/psa-nac-emulator
cd psa-nac-emulator
.\windows\nac-emu.cmd install E:\WSL\nac-emu
.\windows\nac-emu.cmd setup E:\nac-dump
.\windows\nac-emu.cmd shortcut
```

- `install`: the folder is where the distribution's disk goes; without one, `%LOCALAPPDATA%\WSL\nac-emu`. Run again after a failure, it goes on where it stopped.
- `setup`: the folder of [your dump](../docs/DUMP.md), on a disk of the PC and not on the USB stick. Keep it there.
- No dump yet: `.\windows\nac-emu.cmd cockpit --no-hmi --no-phone` opens the window with the simulated car, cluster and bus, without the NAC's screen.

Every other command is the one of the main [README](../README.md): `.\windows\nac-emu.cmd test`, `hmi`, `system`... An argument that starts with a drive (`E:\...`) is turned into its WSL path.

## Good to know

- The emulator runs from `/home/nac/psa-nac-emulator` in the distribution, a clone of the Windows clone. Commit on Windows, then `nac-emu.cmd update`: changes that are not committed are not taken.
- `nac-emu.cmd linux` opens a shell there; the files are at `\\wsl.localhost\nac-emu\home\nac\psa-nac-emulator`.
- Windows PowerShell drops double quotes inside an argument: run `system-ctl qmp '{...}'` from the Linux shell.
- Remove everything, dump data included: `wsl --unregister nac-emu`. This cannot be undone. The dump folder itself stays.

## State

Run on 2026-12-26 on Windows 11 with WSL 3.0.5 (kernel 6.18), **without a dump**: the install, the self-tests that need no dump, the cockpit window with the simulated car. Not run on Windows yet: `setup` with a dump, the factory screens, the whole system, Android Auto.
