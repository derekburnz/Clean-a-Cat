#!/usr/bin/env bash
# Tests for tools/install-rokit.sh (issue 4504): a pretend curl, installer and rokit that are refused a set number of
# times, so no network and nothing is installed. Run by the `quick` job of check.yml and by prepush.sh.
set -euo pipefail
SCRIPT="$(cd "$(dirname "$0")" && pwd)/install-rokit.sh"
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/bin"
export MOCK="$WORK/m"

# refuse <name>: notes the call, and fails while <name>.refusals is above zero.
cat >"$WORK/bin/refuse" <<'SH'
#!/usr/bin/env bash
echo "$1" >>"$MOCK/calls"
left=$(cat "$MOCK/$1.refusals")
if [ "$left" -gt 0 ]; then
	echo $((left - 1)) >"$MOCK/$1.refusals"
	exit 1
fi
SH
# A refused download leaves half a script behind, which must never be run.
cat >"$WORK/bin/curl" <<'SH'
#!/usr/bin/env bash
while [ "$1" != -o ]; do shift; done
echo 'echo half >>"$MOCK/calls"' >"$2"
refuse download || exit 22
cp "$MOCK/installer" "$2"
SH
cat >"$WORK/rokit" <<'SH'
#!/usr/bin/env bash
case "$1" in
authenticate) echo authenticate >>"$MOCK/calls" ;;
install) [ -f rokit.toml ] && refuse tools ;;
esac
SH
chmod +x "$WORK/bin/refuse" "$WORK/bin/curl" "$WORK/rokit"

tried=0
wrong=0
# case_is <name> <download refusals> <installer refusals> <tools refusals> <exit code> <calls wanted>
case_is() {
	local name=$1 code=0 out got
	rm -rf "$MOCK"
	mkdir -p "$MOCK/home"
	echo "$2" >"$MOCK/download.refusals"
	echo "$3" >"$MOCK/installer.refusals"
	echo "$4" >"$MOCK/tools.refusals"
	cat >"$MOCK/installer" <<SH
refuse installer || exit 1
mkdir -p "\$HOME/.rokit/bin" && cp "$WORK/rokit" "\$HOME/.rokit/bin/rokit"
SH
	out=$(cd "$(dirname "$SCRIPT")" && HOME="$MOCK/home" PATH="$WORK/bin:$PATH" GITHUB_PATH="$MOCK/path" GITHUB_PAT=pretend \
		ROKIT_WAITS="0 0 0" bash "$SCRIPT" 2>&1) || code=$?
	got=$(tr '\n' ' ' <"$MOCK/calls")
	tried=$((tried + 1))
	if [ "$code" != "$5" ] || [ "$got" != "$6 " ]; then
		echo "install-rokit-test: \"$name\" ended with $code after \"$got\", wanted $5 after \"$6 \". Output: $out" >&2
		wrong=$((wrong + 1))
	elif [ "$code" = 0 ] && [ "$(cat "$MOCK/path")" != "$MOCK/home/.rokit/bin" ]; then
		echo "install-rokit-test: \"$name\" did not put Rokit on the path of the next steps" >&2
		wrong=$((wrong + 1))
	elif [ "$code" != 0 ] && [[ "$out" != *"::error::"*"run the job again"* ]]; then
		echo "install-rokit-test: \"$name\" did not say what to do. Output: $out" >&2
		wrong=$((wrong + 1))
	fi
}

case_is "GitHub answers" 0 0 0 0 "download installer authenticate tools"
case_is "the installer's download is refused twice" 2 0 0 0 "download download download installer authenticate tools"
case_is "Rokit's own download is refused once" 0 1 0 0 "download installer installer authenticate tools"
case_is "the tools are refused three times" 0 0 3 0 "download installer authenticate tools tools tools tools"
case_is "the installer never comes" 9 0 0 1 "download download download download"
case_is "the tools never come" 0 0 9 1 "download installer authenticate tools tools tools tools"

if [ "$wrong" -gt 0 ]; then
	echo "install-rokit-test: $wrong of $tried cases came out wrong" >&2
	exit 1
fi
echo "install-rokit-test: $tried cases, all as expected"
