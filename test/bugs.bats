#!/usr/bin/env bats

bats_require_minimum_version 1.5.0

# Used by both `setup_file` and `setup`, which are special bats callbacks.
__load_imports__() {
	load 'test_helper/bats-support/load'
	load 'test_helper/bats-assert/load'
	load 'test_helper/util'
}

setup_file() {
	__load_imports__
	setup_default_dsf_git_config
}

setup() {
	__load_imports__
}

teardown_file() {
	teardown_default_dsf_git_config
}

# https://github.com/paulirish/dotfiles/commit/6743b907ff586c28cd36e08d1e1c634e2968893e#commitcomment-13459061
@test "All removed lines are present in diff" {
	output=$( load_fixture "chromium-modaltoelement" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"

	assert_line --index 7 --partial "[BOLD][RED]WebInspector.Dialog"
	assert_line --index 8 --partial "[BOLD][GREEN]WebInspector.Dialog"
}

@test "File with space in the name (#360)" {
	output=$( load_fixture "file_with_space" | $diff_so_fancy )
	run printf "%s" "$output"

	assert_line --index 1 --regexp "added:.*a b"
}

@test "Vanilla diff with add/remove empty lines (#366)" {
	output=$( load_fixture "add_remove_empty_lines" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_line --index 5 --partial "[REVERSE][BOLD][GREEN][BACKG022] [RESET]" # green added line
	assert_line --index 8 --partial "[REVERSE][BOLD][RED][BACKG052] [RESET]" # red removed line
}

@test "recursive vanilla diff -r -bu as Mercurial (#436)" {
	output=$( load_fixture "recursive_default_as_mercurial" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_line --index 1 --partial "modified:"
	assert_line --index 3 --partial "@ language/app.py:1 @"
	assert_line --index 19 --partial "modified:"
	assert_line --index 21 --partial "@ language/__init__.py:1 @"
	assert_line --index 25 --partial "modified:"
	assert_line --index 27 --partial "@ language/README.md:1 @"
}

@test "recursive vanilla diff --recursive -u as Mercurial (#436)" {
	output=$( load_fixture "recursive_longhand_as_mercurial" | $diff_so_fancy )
	run printf "%s" "$output"

	assert_output --regexp 'modified: app.py'
	assert_output --regexp 'modified: __init__.py'
	assert_output --regexp 'modified: README.md'
}

@test "Functional part with bright color (#444)" {
	output=$( load_fixture "move_with_content_change" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"
	assert_line --index 3 --partial  "[BRT-YELLW] height:"
	assert_line --index 8 --partial  "[BOLD][GREEN]bottom: '0'"
	assert_line --index 7 --partial  "[BOLD][RED]bottom: '0'"
}

@test "ANSI Reset without the zero (#469)" {
	output=$( load_fixture "ansi_reset_no_number" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 5 --partial  "History"
}

@test "File copy detection (#349)" {
	output=$( load_fixture "file_copy" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_output --regexp 'Copied first_file to copied_file'
}

@test "diff --recursive support (#394)" {
	output=$( load_fixture "diff_recursive" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_output --regexp 'modified: foo/bar'
	assert_output --regexp 'modified: index.txt'
}

# A recursive diff whose files' common path prefix contains regex
# metacharacters made dsf die with "Unmatched ( in regex" (exit 255), since
# the prefix was interpolated into s/// unquoted. Balanced metachars
# silently mis-stripped instead.
# Repro: printf 'diff --recursive -u /tmp/foo(/a/bar /tmp/foo(/b/bar\n--- /tmp/foo(/a/bar\t2026-03-13 21:35:28.492228513 -0700\n+++ /tmp/foo(/b/bar\t2026-03-13 21:35:47.101220189 -0700\n@@ -1 +1 @@\n-BAR\n+FOO\n' | ./diff-so-fancy
@test "diff --recursive with regex metachars in the path does not abort" {
	run bash -c "cat '${BATS_TEST_DIRNAME}/fixtures/recursive-metachar-path.diff' | $diff_so_fancy 2>&1"

	assert_success
	refute_output --partial "Unmatched ( in regex"
	assert_output --regexp 'modified: bar'
}

# CLI flags used to be dispatched only when stdin was a tty: with piped
# stdin they were silently ignored, and with a tty --version/--help died
# to STDERR with exit 255, so $(diff-so-fancy --version) captured nothing.
# Repro: diff-so-fancy --version </dev/null  (no output, exit 0)
@test "--version works with non-tty stdin, on stdout, exit 0" {
	run --separate-stderr $diff_so_fancy --version </dev/null

	assert_success
	assert_output --partial "Version"
	refute_stderr
}

# Repro: diff-so-fancy --colors </dev/null  (no output, exit 0)
@test "--colors works with non-tty stdin, on stdout, exit 0" {
	run --separate-stderr $diff_so_fancy --colors </dev/null

	assert_success
	assert_output --partial "color.ui"
	refute_stderr
}

@test "--help goes to stdout, exit 0" {
	run --separate-stderr $diff_so_fancy --help </dev/null

	assert_success
	assert_output --partial "Usage:"
	refute_stderr
}

@test "unknown flag is silently ignored and piped input still processes" {
	run --separate-stderr bash -c "cat '${BATS_TEST_DIRNAME}/fixtures/recursive-metachar-path.diff' | $diff_so_fancy --bogus-flag"

	assert_success
	refute_stderr
	assert_output --regexp 'modified: bar'
}

@test "Remove a \n at the end of a file (#474)" {
	output=$( load_fixture "remove_slashn_eof" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"
	assert_line --index 6 --partial "[BOLD][RED]three[RESET]"
	assert_line --index 7 --partial "[BOLD][GREEN]three[RESET]"
}

@test "Single line input passes through d-s-f (#511)" {
	output=$( load_fixture "oneline" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 0 --regexp "one line"
}

@test "In 'git show' mode we highlight the commit (#398)" {
	output=$( load_fixture "gitshow" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"

	assert_line --index 1 --regexp "commit 943ef89c4"
	assert_line --index 6 --regexp "^\[COLOR227\]──────────────────────────┐"
	assert_line --index 8 --regexp "^\[COLOR227\]──────────────────────────┘"
}

@test "In 'git show' mode with ISO date we add a human time (#540)" {
	output=$( load_fixture "gitshow-iso" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"

	assert_line --index 4 --regexp "ago"
}

@test "Context lines starting with dash are not colored as removal (#542)" {
	output=$( load_fixture "markdown-list" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	# Context lines with dash content should have NO color
	assert_line --index 5 --regexp '^- milk$'
	assert_line --index 8 --regexp '^- butter$'

	# Removal line should be RED
	assert_line --index 6 --regexp '^\[BOLD\]\[RED\].*eggs'

	# Addition line should be GREEN
	assert_line --index 7 --regexp '^\[BOLD\]\[GREEN\].*bread'
}

@test "Patch mode line count matches on add/delete" {
	for fixture in add_file_with_content delete_file_with_content; do
		local in out
		in=$( load_fixture "$fixture" | wc -l )
		out=$( load_fixture "$fixture" | $diff_so_fancy --patch | wc -l )
		[ "$in" -eq "$out" ] || fail "fixture '$fixture': $in input lines but $out output lines"
	done

	for fixture in add_empty_file remove_empty_file; do
		local bare in out
		bare=$( load_fixture "$fixture" | sed -n '/^diff --git/,$p' )
		in=$( printf '%s\n' "$bare" | wc -l )
		out=$( printf '%s\n' "$bare" | $diff_so_fancy --patch | wc -l )
		[ "$in" -eq "$out" ] || fail "fixture '$fixture' (bare): $in input lines but $out output lines"
	done
}

@test "File with a 'b/' prefix inside the name (#549)" {
	output=$( load_fixture "file-with-b-prefix-in-name" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_line --index 0 --partial "my b/file.txt changed file mode from 100644 to 100755"
	assert_line --index 4 --partial "@ my b/old.txt:1 @"
}

@test "Binary file with ' and ' in the name (#547)" {
	output=$( load_fixture "binary-modified-name-with-and" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 1 --partial "modified: a and b.png (binary)";
}

# With the default core.quotePath git puts file names that are not plain ASCII
# in quotes and escapes them: "a/caf\303\251.txt". The quotes hid the a/ and b/
# prefixes, so every modified file looked like a rename.
@test "Quoted file names are readable (#564)" {
	output=$( load_fixture "quoted-file-names" | $diff_so_fancy | strip_ansi )
	run printf "%s" "$output"

	assert_line "modified: café.txt"
	assert_line "@ café.txt:1 @"
	assert_line "added: façade.txt"
	assert_line "naïve.sh changed file mode from 100644 to 100755"
	assert_line 'modified: say "hi".txt'
	assert_line "modified: señal.bin (binary)"
	assert_line "deleted: über.txt"
	assert_line "@ über.txt:1 @"
	assert_line "renamed: старо.txt to ново.txt"
}

@test "Quoted text inside a hunk is not changed (#564)" {
	output=$( printf -- '--- a/f.sql\n+++ b/f.sql\n@@ -1 +1 @@\n--- "a/caf\\303\\251"\n+++ "b/caf\\303\\251"\n' | $diff_so_fancy | strip_ansi )
	run printf "%s" "$output"

	assert_line --index 4 '-- "a/caf\303\251"'
	assert_line --index 5 '++ "b/caf\303\251"'
}

# A diff that ends right after 'old mode' made dsf warn about an
# uninitialized value and abort (`use warnings FATAL => 'all'`).
@test "Truncated diff ending on an 'old mode' line (#550)" {
	run bash -c "cat '${BATS_TEST_DIRNAME}/fixtures/truncated-old-mode.diff' | $diff_so_fancy 2>&1"

	assert_success
	refute_output --partial "uninitialized value"
	assert_line --index 0 --partial "old mode 100644"
}

# A diff whose last line lacks a trailing newline made dsf die with
# "Use of uninitialized value $2" (`use warnings FATAL => 'all'`) in
# insert_reset_at_line_end(), printing partial output and exiting 255.
# Repro: printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+b' | ./diff-so-fancy
# The fixture is stored without its final newline (last byte is 'b').
@test "Input whose last line lacks a trailing newline does not abort" {
	run bash -c "cat '${BATS_TEST_DIRNAME}/fixtures/no-trailing-newline.diff' | $diff_so_fancy 2>&1"

	assert_success
	refute_output --partial "uninitialized value"
	assert_output --partial "b"
}

# Latin-1 bytes in the input are not valid UTF-8 and used to abort dsf under
# `use warnings FATAL => 'all'`. Input is tolerated and the bad bytes pass through.
@test "Invalid UTF-8 input does not abort (Latin-1 bytes)" {
	run bash -c "cat '${BATS_TEST_DIRNAME}/fixtures/invalid-utf8.diff' | $diff_so_fancy 2>&1"

	assert_success
	refute_output --partial "does not map to Unicode"
	assert_output --partial "new"
}

# Craft an ISO `Date:` line showing a wall clock `seconds_ago` old in the
# zone with the given offset from UTC (label like -0330 or +0530).
iso_date_ago() {
	LC_ALL=C perl -MPOSIX=strftime -e 'print strftime("%Y-%m-%d %H:%M:%S $ARGV[2]", gmtime(time() - $ARGV[0] + $ARGV[1]))' -- "$1" "$2" "$3"
}

# git_datestr_unixtime() split the zone into hours via truncating int() and
# minutes via a floored %, shifting -0330 dates by +1h40m, so the humanized
# suffix flipped at the wrong boundary (a 65-minute-old date read as
# "35 minutes in the future").
@test "Humanized dates flip at the hour boundary in -0330" {
	date_55=$(iso_date_ago 3300 -12600 -0330)
	run bash -c "printf 'Date: $date_55\n' | $diff_so_fancy 2>&1"
	assert_success
	assert_output --partial "55 minutes ago"

	date_65=$(iso_date_ago 3900 -12600 -0330)
	run bash -c "printf 'Date: $date_65\n' | $diff_so_fancy 2>&1"
	assert_success
	assert_output --partial "1 hour ago"
}

@test "Humanized dates flip at the hour boundary in +0530" {
	# Control: positive fractional zones were already correct; pin that
	# the fix didn't move them.
	date_65=$(iso_date_ago 3900 19800 +0530)
	run bash -c "printf 'Date: $date_65\n' | $diff_so_fancy 2>&1"
	assert_success
	assert_output --partial "1 hour ago"
}

# A non-SGR CSI sequence (e.g. \e[K "erase in line") inside a content line
# used to render a stray visible tail: sanitize_display() stripped only the
# ESC plus one char, leaving the `K` behind.
# Repro: printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+\x1b[Kb\n' | ./diff-so-fancy
@test "Non-SGR CSI sequences leave no tail in the output" {
	output=$( load_fixture "csi-sequence" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_success
	assert_line --index 5 --regexp "^b$"
	refute_output --partial "K"
}

# strip_leading_indicators() deliberately wraps (${ansi_color_regex}) a
# second time: the outer group always participates, so $1 is defined for
# the s/// replacement, while the +/- indicator lands in $5 (every other
# branch reads $4). "Normalizing" the wrap breaks both halves: $1 goes
# undef (fatal under `use warnings FATAL`) and the indicator read misses,
# so plain +/- lines come out uncolored. This pins that contract, where
# manual coloring depends on it.
@test "Plain +/- lines are stripped and manually colored (capture groups)" {
	output=$( printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+b\n' | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_success
	assert_line --index 4 --regexp "^\[BOLD\]\[RED\]a\[RESET\]$"
	assert_line --index 5 --regexp "^\[BOLD\]\[GREEN\]b\[RESET\]$"
}

@test "File names are complete with diff.noprefix (#565)" {
	local config="$BATS_TEST_TMPDIR/gitconfig"
	cp "$GIT_CONFIG" "$config"
	git config --file "$config" diff.noprefix true
	output=$(load_fixture "file-names-noprefix" | GIT_CONFIG="$config" "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"
	assert_line "@ docs/gone.txt:1 @"
	assert_line "foo changed file mode from 100644 to 100755"
	assert_line "added: my dir/empty file.txt"
	assert_line "my dir/run me.sh changed file mode from 100644 to 100755"
	assert_line "src/old name.sh changed file mode from 100644 to 100755"
	assert_line "added: x/empty.txt"
	assert_line "deleted: x/gone.txt"
	assert_line "x/tool.sh changed file mode from 100644 to 100755"
}

@test "File named 0 keeps its name (#565)" {
	output=$(printf 'diff --git a/0 b/0\nold mode 100644\nnew mode 100755\n' | "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"
	assert_line "0 changed file mode from 100644 to 100755"
}

@test "Patch mode balances consecutive mode-only file headers (#566)" {
	local fixture="$BATS_TEST_DIRNAME/fixtures/multiple-mode-changes.diff"
	run --keep-empty-lines "$diff_so_fancy" --patch < "$fixture"
	assert_success
	assert_equal "${#lines[@]}" 13
	assert_line --index 2 --partial "a.txt changed file mode from 100644 to 100755"
	assert_line --index 5 --partial "b.txt changed file mode from 100755 to 100644"
	assert_line --index 8 --partial "modified: c.txt"
}

# The number of columns to strip from a hunk was still set when the next commit
# started, so its message, "---" line and diffstat lost their first column
@test "Later commits in git log -p keep their indentation (#567)" {
	output=$(load_fixture "log-with-stat" | "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"
	assert_success
	assert_line "    first commit"
	assert_line "    second commit"
	assert_line " two.txt | 2 +-"
	assert_line " 1 file changed, 1 insertion(+), 1 deletion(-)"

	# The lines of the hunks are still stripped
	assert_line "bar"
	refute_line "+bar"
}

@test "A commit after a merge commit keeps its indentation (#567)" {
	output=$(printf '%s\n' \
		'commit aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa' '' '    a merge' '' \
		'diff --cc f' 'index 1111111,2222222..3333333' '--- a/f' '+++ b/f' \
		'@@@ -1,1 -1,1 +1,2 @@@' '++both' ' -one' '+ two' '' \
		'commit bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb' '' '    a change' '---' \
		' f | 1 +' | "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"
	assert_success
	assert_line "both"
	assert_line "    a change"
	assert_line -- "---"
	assert_line " f | 1 +"
}

@test "Empty file changes, renames and copies keep the file name 0 (#568)" {
	output=$(load_fixture "zero-file-name" | "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"

	assert_line "added: 0"
	assert_line "deleted: 0"
	assert_line "renamed: f to 0"
	assert_line "Copied 0 to copy"
	assert_line "renamed: 0 to 01"
	assert_line "Copied 01 to 0"
}

@test "Later hunks honor the context in git diff -U0 (#571)" {
	run "$diff_so_fancy" <<'DIFF'
diff --git a/f b/f
index 0ff3bbb..1d88ce0 100644
--- a/f
+++ b/f
@@ -6 +6 @@
-6
+six
@@ -16 +16 @@
-16
+sixteen
DIFF
	assert_success
	assert_output --partial "@ f:6 @"
	assert_output --partial "@ f:16 @"
}

@test "Dates from git log --date=local use the local time zone (#570)" {
	local stamp
	stamp=$(TZ=EST5 LC_ALL=C perl -MPOSIX=strftime -e 'print strftime("%a %b %d %H:%M:%S %Y", localtime(time() - 3900))')
	run env TZ=EST5 "$diff_so_fancy" <<< "Date:   $stamp"

	assert_success
	assert_output "Date:   $stamp (1 hour ago)"
}

@test "Patch mode keeps the next hunk aligned after binary changes (#569)" {
	local fixture="$BATS_TEST_DIRNAME/fixtures/binary-patch.diff"
	run --keep-empty-lines "$diff_so_fancy" --patch < "$fixture"
	assert_success
	assert_equal "${#lines[@]}" 20
	assert_line --index 1 --partial "modified: binary (binary)"
	assert_line --index 5 --partial "deleted:"
	assert_line --index 9 --partial "added:"
	assert_line --index 15 --partial "@ file3:"
}
