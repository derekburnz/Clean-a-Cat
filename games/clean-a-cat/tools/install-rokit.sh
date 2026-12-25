#!/usr/bin/env bash
# Installs Rokit and the tools pinned in rokit.toml on a GitHub runner (the gate job of check.yml, and publish.yml).
# Everything here is downloaded from GitHub, which answers 503 now and then: on 2026-12-25 that alone turned a dev
# publish and a pull request's check red (issue 4504). So each download is tried up to four times, about a minute in
# all, and only then does the run stop, with a line that says what to do.
#
# The installer is saved to a file and run once it is whole: a retry on a piped curl can feed bash half a script twice.
# GITHUB_PAT (the job's token) lifts GitHub's limit on release lookups. Test: tools/install-rokit-test.sh, which sets
# ROKIT_INSTALLER_URL and ROKIT_WAITS (the seconds before each new try).
set -euo pipefail

ROOT=$(git rev-parse --show-toplevel)
URL=${ROKIT_INSTALLER_URL:-https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh}
read -ra WAITS <<<"${ROKIT_WAITS:-5 15 40}"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# again <what> <command...>: runs the command until it works.
again() {
	local what=$1 wait
	shift
	for wait in "${WAITS[@]}"; do
		if "$@"; then return 0; fi
		echo "$what failed, retrying in $wait seconds"
		sleep "$wait"
	done
	if "$@"; then return 0; fi
	echo "::error::$what: no luck after $((${#WAITS[@]} + 1)) tries, most likely GitHub is busy: run the job again. Right after a change to rokit.toml, check its versions first."
	exit 1
}

# The installer leaves its zip in the folder it runs in.
run_installer() { (cd "$WORK" && bash install.sh); }
install_tools() { (cd "$ROOT" && rokit install --no-trust-check); }

again "Downloading Rokit's installer" curl -fsSL --connect-timeout 20 --max-time 60 -o "$WORK/install.sh" "$URL"
again "Installing Rokit" run_installer
export PATH="$HOME/.rokit/bin:$PATH"
if [ -n "${GITHUB_PATH:-}" ]; then echo "$HOME/.rokit/bin" >>"$GITHUB_PATH"; fi
if [ -n "${GITHUB_PAT:-}" ]; then rokit authenticate github --token "$GITHUB_PAT" --skip-verify; fi
again "Installing the tools in rokit.toml" install_tools
