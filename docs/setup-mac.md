# Setup: macOS and COE servers

Run every command in Terminal (zsh), line by line.

## 1. Homebrew

Skip if `brew --version` already prints a version.

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Source: https://brew.sh

## 2. Simulation tools

```bash
brew install icarus-verilog verilator python git
python3 -m pip install --user numpy
```

Check:

```bash
iverilog -V | head -1
verilator --version
python3 -c "import numpy; print(numpy.__version__)"
```

## 3. Waveform viewer

```bash
brew install --cask gtkwave
```

[VERIFY: the GTKWave cask has been unreliable on recent macOS releases.] If it
does not open, use Surfer instead (https://surfer-project.org) and open
`sim/<tb>.vcd` from its File menu.

## 4. GitHub access

```bash
ssh-keygen -t ed25519 -C "<your GitHub email>"
pbcopy < ~/.ssh/id_ed25519.pub
```

Paste the key at GitHub > Settings > SSH and GPG keys > New SSH key. Accept the
collaborator invite for `JacobHC3/eece7353-fft` from the email, then:

```bash
mkdir -p ~/dev && cd ~/dev
git clone git@github.com:JacobHC3/eece7353-fft.git
cd eece7353-fft
git config user.name "<your name>"
git config user.email "<your GitHub email>"
```

## 5. First run

```bash
make help
make vectors
make sim TB=tb_<block>
```

A run ends with `TEST PASSED` or `TEST FAILED`; `make` exits non-zero on failure.

## 6. Branch workflow

```bash
git switch main && git pull
git switch -c <block-name>
# edit, then:
git add rtl/<file>.v tb/<file>.v
git commit -m "<what changed>"
git push -u origin <block-name>
```

Open a pull request on GitHub and request review from the other team member.

## 7. COE servers

<!-- Fill in after first login: hostname, how to load Cadence/Synopsys tools,
     and whether iverilog is available there. -->

```bash
ssh <NU username>@<COE hostname>
```

[VERIFY: COE hostname and the module/setup commands for Xcelium (`xrun`) and VCS.]
The testbenches are plain Verilog-2005, so the same files run in `xrun` or `vcs`.
