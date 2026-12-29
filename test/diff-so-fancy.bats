#!/usr/bin/env bats

# Helper invoked by `setup_file` and `setup`, which are special bats callbacks.
__load_imports__() {
	load 'test_helper/bats-support/load'
	load 'test_helper/bats-assert/load'
	load 'test_helper/util'
}

setup_file() {
	__load_imports__
	set_env
	setup_default_dsf_git_config
	# bats fails to handle our multiline result, so we save to $output ourselves
	__dsf_cached_output="$( load_fixture "ls-function" | $diff_so_fancy )"
	export __dsf_cached_output
}

setup() {
	__load_imports__
	output="${__dsf_cached_output}"
}

teardown_file() {
	teardown_default_dsf_git_config
}

################################################################################
################################################################################

@test "diff-so-fancy runs and exits without error" {
	load_fixture "ls-function" | $diff_so_fancy
	run assert_success
}

@test "index line is removed entirely" {
	refute_output --partial "index 33c3d8b..fd54db2 100644"
}

@test "+/- line symbols are stripped" {
	run printf "%s" "$output"
	refute_line --index 9 --regexp "\+    set -x CLICOLOR_FORCE 1"
	refute_line --index 22 --regexp "-    eval \"env CLICOLOR"
}

@test "+/- line symbols are stripped (truecolor)" {
	output=$( load_fixture "truecolor" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	# Make sure there is no `+` or `-` at the start of the line
	assert_line --index 7 --regexp '^\[BOLD\]\[COLOR\(220,50,47\)\].*git'
	assert_line --index 9 --regexp '^\[BOLD\]\[COLOR\(133,153,0\)\].*git'
}

@test "empty lines added/removed are marked" {
	output=$( load_fixture "ls-function" | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_line --index 7 --regexp  "^\[REVERSE\]\[BOLD\]\[GREEN\] \[RESET\]"
	assert_line --index 24 --regexp "^\[REVERSE\]\[BOLD\]\[RED\] \[RESET\]"
}

@test "diff --git line is removed entirely" {
	# test against ls-function
	refute_output --partial "diff --git a/fish/functions/ls.fish"
	# test with git config diff.noprefix true
	output=$( load_fixture "noprefix" | $diff_so_fancy )
	refute_output --partial "diff --git setup-a-new-machine.sh"
}

@test "header format uses a native line-drawing character" {
	header=$( load_fixture "ls-function" | $diff_so_fancy | head -n8 )
	run printf "%s" "$header"
	assert_line --index 0 --partial "─────"
	assert_line --index 1 --partial "modified: fish/functions/ls.fish"
	assert_line --index 2 --partial "─────"
}

@test "COLUMNS states the width to render for" {
	# $TERM is unset so that `tput cols` fails. An ncurses tput reads $COLUMNS itself,
	# and would hide whether diff-so-fancy reads it too.
	ruler=$( load_fixture "ls-function" | env -u TERM COLUMNS=40 $diff_so_fancy | head -n1 | strip_ansi )
	assert_equal "${#ruler}" 40
}

@test "COLUMNS is ignored unless it holds a positive number" {
	detected=$( load_fixture "ls-function" | env -u COLUMNS $diff_so_fancy | head -n1 | strip_ansi )

	for columns in 0 -80 wide; do
		ruler=$( load_fixture "ls-function" | COLUMNS="$columns" $diff_so_fancy | head -n1 | strip_ansi )
		assert_equal "${#ruler}" "${#detected}"
	done
}

# see https://git.io/vrOF4
@test "Should not show unicode bytes in hex if missing LC_*/LANG _and_ piping the output" {
	unset LESSCHARSET LESSCHARDEF LC_ALL LC_CTYPE LANG
	# pipe to cat(1) so we don't open stdout
	header=$( printf "%s" "$(load_fixture "ls-function" | $diff_so_fancy | cat)" | head -n8 )
	run printf "%s" "$header"
	assert_line --index 0 --partial "-----"
	assert_line --index 1 --partial "modified: fish/functions/ls.fish"
	assert_line --index 2 --partial "-----"
	set_env # reset env
}

@test "Leading dashes are not handled as modified" {
	output=$( load_fixture "leading-dashes" | $diff_so_fancy )
	refute_output --partial "modified: Callback"
}

@test "Handle binary modifications" {
	output=$( load_fixture "binary-modified" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 1 --partial "modified: cancel.png (binary)";
}

@test "Binary modifications keep one-letter directories with diff.noprefix" {
	local config="$BATS_TEST_TMPDIR/gitconfig"
	cp "$GIT_CONFIG" "$config"
	git config --file "$config" diff.noprefix true
	output=$(load_fixture "binary-modified-noprefix" | GIT_CONFIG="$config" "$diff_so_fancy")
	run printf "%s" "$output"
	assert_output --partial "modified: x/logo.bin (binary)"
}

@test "File names are complete with diff.noprefix" {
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

@test "File named 0 keeps its name" {
	output=$(printf 'diff --git a/0 b/0\nold mode 100644\nnew mode 100755\n' | "$diff_so_fancy" | strip_ansi)
	run printf "%s" "$output"
	assert_line "0 changed file mode from 100644 to 100755"
}

@test "Handle unicode characters in diff output" {
	output=$( load_fixture "unicode" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 5 --partial "åäöç"
}

@test "Correctly handle hunk definition with no comma" {
	output=$( load_fixture "hunk_no_comma" | $diff_so_fancy )
	# On single line removes there is NO comma in the hunk,
	# make sure the first column is still correctly stripped.
	run printf "%s" "$output"
	assert_line --index 5 --regexp "after"
}

@test "Empty file add" {
	output=$( load_fixture "add_empty_file" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 7 --regexp "added:.*empty_file.txt"
}

@test "Empty file delete" {
	output=$( load_fixture "remove_empty_file" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 7 --regexp "deleted:.*empty_file.txt"
}

@test "Move with content change" {
	output=$( load_fixture "move_with_content_change" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 1 --regexp "renamed:"
}

@test "Mercurial support" {
	output=$( load_fixture "hg" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 1 --regexp "modified: hello.c"
}

@test "Handle file renames" {
	output=$( load_fixture "file-rename" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 1 --partial "renamed:"
	assert_line --index 1 --partial "Changes.new"
	assert_line --index 1 --partial "bin/"
}

@test "header_clean 'added:'" {
	output=$( load_fixture "file-moves" | $diff_so_fancy )
	assert_output --regexp 'added:.*hello.txt'
}

@test "header_clean 'modified:'" {
	output=$( load_fixture "file-moves" | $diff_so_fancy )
	assert_output --partial 'modified: appveyor.yml'
}

@test "header_clean 'deleted:'" {
	output=$( load_fixture "file-moves" | $diff_so_fancy )
	assert_output --regexp 'deleted:.*circle.yml'
}

@test "header_clean permission changes" {
	output=$( load_fixture "file-perms" | $diff_so_fancy )
	assert_output --partial 'circle.yml changed file mode from 100644 to 100755'
}

@test "header_clean 'new file mode' is removed" {
	output=$( load_fixture "file-perms" | $diff_so_fancy )
	refute_output --partial 'new file mode'
}

@test "header_clean 'deleted file mode' is removed" {
	output=$( load_fixture "file-perms" | $diff_so_fancy )
	refute_output --partial 'deleted file mode'
}

@test "header_clean remove 'git --diff' header" {
	output=$( load_fixture "file-perms" | $diff_so_fancy )
	refute_output --partial 'diff --git'
}

@test "Reworked hunks" {
	output=$( load_fixture "file-moves" | $diff_so_fancy )
	run printf "%s" "$output"

	assert_line --index 48 --partial "@ package.json:1 @"
	assert_line --index 81 --partial "@ square.yml:1 @"
}

@test "Reworked hunks (noprefix)" {
	output=$( load_fixture "noprefix" | $diff_so_fancy )
	assert_output --partial '@ setup-a-new-machine.sh:33 @'
	assert_output --partial '@ setup-a-new-machine.sh:219 @'
}

@test "Reworked hunks (deleted files)" {
	output=$( load_fixture "dotfiles" | $diff_so_fancy )
	run printf "%s" "$output"

	assert_line --index 188 --partial "@ bin/diff-so-fancy:1 @"
}

@test "Hunk formatting: @@@ -A,B -C,D +E,F @@@" {
	# stderr forced into output
	output=$( load_fixture "complex-hunks" | $diff_so_fancy 2>&1 )
	run printf "%s" "$output"

	assert_output --regexp "@ libs/header_clean/header_clean.pl:107 @"
	refute_output --partial 'Use of uninitialized value'
}

@test "Hunk formatting: @@ -1,6 +1,6 @@" {
	output=$( load_fixture "first-three-line" | $diff_so_fancy )
	assert_output --partial '@ package.json:3 @'
}

@test "Hunk formatting: @@ -1 0,0 @@" {
	output=$( load_fixture "single-line-remove" | $diff_so_fancy )
	run printf "%s" "$output"
	assert_line --index 4 --regexp 'var delayedMessage = "It worked";'
}

@test "Three way merge" {
	output=$( load_fixture "complex-hunks" | $diff_so_fancy )
	# Lines should not have + or - in at the start
	refute_output --partial '-	my $foo = shift(); # Array passed in by reference'
	refute_output --partial '+	my $array = shift(); # Array passed in by reference'
	refute_output --partial ' sub parse_hunk_header {'
}

@test "mnemonicprefix handling" {
	output=$( load_fixture "mnemonicprefix" | $diff_so_fancy )
	assert_output --partial 'modified: test/header_clean.bats'
}

@test "non-git diff parsing" {
	output=$( load_fixture "weird" | $diff_so_fancy )
	run printf "%s" "$output"

	assert_line --index 1 --partial "modified: doc/manual.xml.head"
	assert_line --index 3 --partial "@ doc/manual.xml.head:8355 @"
}

@test "Short headers" {
	output=$( load_fixture "single-line-remove" | $diff_so_fancy --shortHeaders 1)
	run printf "%s" "$output"
	assert_line --index 1 --regexp 'deleted: .*@ 1'
}

@test "In 'git show' mode fileNameRulerShape switches file name boxes to rulers" {
	# By default the file names are drawn in a box
	output=$( load_fixture "gitshow" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"
	assert_line --index 6 --partial "┐"

	# With fileNameRulerShape=ruler they are drawn as full width rulers
	git config --file "$(dsf_test_git_config)" diff-so-fancy.fileNameRulerShape ruler
	output=$( load_fixture "gitshow" | $diff_so_fancy | $ansi_reveal)
	git config --file "$(dsf_test_git_config)" --unset diff-so-fancy.fileNameRulerShape
	run printf "%s" "$output"
	refute_line --index 6 --partial "┐"
}

@test "In 'git show' mode we add a human time to the date" {
	output=$( load_fixture "gitshow" | $diff_so_fancy | $ansi_reveal)
	run printf "%s" "$output"

	assert_line --index 4 --regexp "ago"
}
