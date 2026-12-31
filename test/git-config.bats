#!/usr/bin/env bats

# Used by both `setup_file` and `setup`, which are special bats callbacks.
__load_imports__() {
	load 'test_helper/bats-support/load'
	load 'test_helper/bats-assert/load'
	load 'test_helper/util'
}

# ansi related values
escape=$'\e'
ansi_bold=1
ansi_dim=2
ansi_ul=4
ansi_reverse=7

# hash of colors
declare -Ag ansi_colors=(
    [black]='0'
    [red]='1'
    [green]='2'
    [yellow]='3'
    [blue]='4'
    [magenta]='5'
    [cyan]='6'
    [white]='7'
    [default]='9'
)

# get a foreground or background color code
ansi_color() {
    color=$1
    incr=$2
    base_code=$((30+$incr))

    # handle bright prefix
    if [[ "${1}" =~ (bright)(.*) ]]
    then
        color=${BASH_REMATCH[2]}
        base_code=$((90+$incr))
    fi
    code=$(($base_code+${ansi_colors[$color]}))
    echo "$code"
}

# get a foreground color code
fg_color() {
    ansi_color $1 0
}

# get a background color code
bg_color() {
    ansi_color $1 10
}

# get rgb color codes from hex
rgb_color() {
    incr=$2
    base_code=$((38+$incr))
    [[ $1 =~ ^.(..)(..)(..)$ ]]
    rgb1="${BASH_REMATCH[1]}"
    rgb2="${BASH_REMATCH[2]}"
    rgb3="${BASH_REMATCH[3]}"
    echo "${base_code};2;$(( 16#${rgb1} ));$(( 16#${rgb2} ));$(( 16#${rgb3} ))"
}

# get a foreground color code
fg_rgb_color() {
    rgb_color $1 0
}

# get a background color code
bg_rgb_color() {
    rgb_color $1 10
}

# build config using passed in values
setup_dsf_git_config() {
  GIT_CONFIG="$(dsf_test_git_config)" || return $?
  cat > "${GIT_CONFIG}" <<EOF || return $?
[color "diff"]
$1

EOF
  export GIT_CONFIG
  export GIT_CONFIG_NOSYSTEM=1
}

setup_file() {
	__load_imports__
	# setup_default_dsf_git_config
}

setup() {
	__load_imports__
}

teardown_file() {
	teardown_default_dsf_git_config
}

# General description of how colors are applied
# meta = header
# frag = @ filenames
# func = function name after frag
# old  = - lines
# new  = + lines

@test "Test color attributes are removed" {
    config="
	meta = bold ul blink italic strike green no-reverse
	frag = nobold nodim noul noblink noreverse noitalic nostrike blue white
	func = dim reverse white purple
	old = no-bold no-dim no-ul no-blink no-reverse no-italic no-strike red yellow
	new = brightgreen
	whitespace = red reverse
    "
    setup_dsf_git_config "$config"

	output=$( load_fixture "leading-dashes" | $diff_so_fancy )
	run printf "%s" "$output"

    fg_green=$(fg_color green)
    fg_blue=$(fg_color blue)
    fg_red=$(fg_color red)
    fg_brightgreen=$(fg_color brightgreen)
    bg_white=$(bg_color white)
    bg_yellow=$(bg_color yellow)

    assert_line --index 0 --partial  "${escape}[${ansi_bold};${ansi_ul};${fg_green}m"
    assert_line --index 3 --partial  "${escape}[${fg_blue};${bg_white}m@"
    assert_line --index 6 --partial  "${escape}[${fg_red};${bg_yellow}m--"
    assert_line --index 7 --partial  "${escape}[${fg_brightgreen}m--"
}

@test "Test normal and default git colors" {
    config="
	frag = normal default
	old = default
    "
    setup_dsf_git_config "$config"

	output=$( load_fixture "leading-dashes" | $diff_so_fancy )
	run printf "%s" "$output"

    fg_default=$(fg_color default)
    bg_default=$(bg_color default)

    assert_line --index 3 --partial  "${escape}[${bg_default}m@"
    assert_line --index 6 --partial  "${escape}[${fg_default}m--"
}

@test "Numeric zero is accepted as a Git foreground or background color" {
    config="
	meta = 0
	frag = 0 7
	old = 1 0
    "
    setup_dsf_git_config "$config"

    run "$diff_so_fancy" < "$BATS_TEST_DIRNAME/fixtures/leading-dashes.diff"
    assert_success
    assert_line --index 0 --partial "${escape}[30m"
    assert_line --index 3 --partial "${escape}[30;47m@"
    assert_line --index 6 --partial "${escape}[31;40m--"
}

# Special characters in git config must be quoted (word or all values)
@test "Test rgb git colors" {
    rgb="#408050"
    config="
	frag = \"${rgb}\" default
	old = normal \"${rgb}\"
    "
    setup_dsf_git_config "$config"

	output=$( load_fixture "leading-dashes" | $diff_so_fancy )
	run printf "%s" "$output"

    fg_rgb=$(fg_rgb_color "${rgb}")
    bg_default=$(bg_color default)
    bg_rgb=$(bg_rgb_color "${rgb}")

    assert_line --index 3 --partial  "${escape}[${fg_rgb};${bg_default}m@"
    assert_line --index 6 --partial  "${escape}[${bg_rgb}m--"
}

# `git config --list` prints value-less keys bare (e.g. a lone
# `markEmptyLines` under `[diff-so-fancy]`); git treats them as true, but
# d-s-f used to drop such lines and fall back to each key's default.
setup_bare_bool_git_config() {
  GIT_CONFIG="$(dsf_test_git_config)" || return $?
  cat > "${GIT_CONFIG}" <<EOF || return $?
$1
EOF
  export GIT_CONFIG
  export GIT_CONFIG_NOSYSTEM=1
}

@test "Bare diff-so-fancy boolean means true (shortHeaders)" {
    # shortHeaders defaults to false, so a bare key observably changes the
    # output only when the bare boolean is honored.
    setup_bare_bool_git_config '[diff-so-fancy]
	shortHeaders'

	output=$( printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+b\n' | $diff_so_fancy )
	run printf "%s" "$output"

	assert_output --partial "@ 1"
	refute_output --partial "@ f:1 @"
}

@test "Bare markEmptyLines boolean means true" {
    setup_bare_bool_git_config '[diff-so-fancy]
	markEmptyLines'

	output=$( printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-\n+\n' | $diff_so_fancy | $ansi_reveal )
	run printf "%s" "$output"

	assert_line --index 4 --partial "[REVERSE][BOLD][RED][BACKG052] [RESET]"
	assert_line --index 5 --partial "[REVERSE][BOLD][GREEN][BACKG022] [RESET]"
}

@test "Bare diff.noprefix boolean is honored" {
    setup_bare_bool_git_config '[diff]
	noprefix'

	output=$( printf 'diff --git a/f b/f\nindex 111..222 100644\n--- a/f\n+++ b/f\n@@ -1 +1 @@\n-a\n+b\n' | $diff_so_fancy )
	run printf "%s" "$output"

	# With noprefix honored, the a//b/ prefixes are kept as part of the
	# names, so these identical files read as a rename instead of a modify.
	assert_output --partial "renamed:"
}

@test "Numeric zero disables diff-so-fancy.changeHunkIndicators" {
    setup_bare_bool_git_config '[diff-so-fancy]
	changeHunkIndicators = 0'

    run "$diff_so_fancy" < "$BATS_TEST_DIRNAME/fixtures/leading-dashes.diff"
    assert_success
    assert_output --partial "@@ -113,7 +113,7 @@"
}

@test "Git's off and empty values disable default-on options (#574)" {
    for value in off OFF ""; do
        setup_bare_bool_git_config "[diff-so-fancy]
            changeHunkIndicators = $value"

        run "$diff_so_fancy" < "$BATS_TEST_DIRNAME/fixtures/leading-dashes.diff"
        assert_success
        assert_output --partial "@@ -113,7 +113,7 @@"
    done
}
