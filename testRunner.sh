#!/usr/bin/env bash
set -euo pipefail

RED=''
GREEN=''
NC=''
if [[ -t 1 && "${TERM:-dumb}" != dumb && -z "${NO_COLOR:-}" ]]; then
    RED=$'\033[0;31m'
    GREEN=$'\033[0;32m'
    NC=$'\033[0m'
fi

show_choice_prompt() {
    local message="$1"
    shift
    local -a options=("$@")
    local choice option index

    while true; do
        printf '%s\n' "$message" >&2
        for index in "${!options[@]}"; do
            printf '%s: %s\n' "$((index + 1))" "${options[$index]}" >&2
        done

        if ! IFS= read -r -p "Enter number (Enter selects the default): " choice; then
            echo >&2
            echo "Input closed. Cancelled." >&2
            exit 1
        fi

        if [[ -z "$choice" ]]; then
            for option in "${options[@]}"; do
                if [[ "$option" == *"(default)"* ]]; then
                    printf '%s' "$option"
                    return
                fi
            done
            printf '%s' "${options[0]}"
            return
        fi

        if [[ "$choice" =~ ^[0-9]+$ ]] && (( ${#choice} <= ${#options[@]} )); then
            choice_number=$((10#$choice))
            if (( choice_number >= 1 && choice_number <= ${#options[@]} )); then
                printf '%s' "${options[$((choice_number - 1))]}"
                return
            fi
        fi
        echo "Invalid selection. Please try again." >&2
    done
}

read_index() {
    local prompt="$1"
    local maximum="$2"
    local value

    while true; do
        if ! IFS= read -r -p "$prompt" value; then
            echo >&2
            echo "Input closed. Cancelled." >&2
            exit 1
        fi
        if [[ "$value" =~ ^[1-9][0-9]*$ ]] &&
            (( ${#value} <= ${#maximum} )) &&
            (( value <= maximum )); then
            printf '%s' "$value"
            return
        fi
        printf 'Enter a whole number between 1 and %s.\n' "$maximum" >&2
    done
}

read_value=""
read_line() {
    local prompt="$1"
    if ! IFS= read -r -p "$prompt" read_value; then
        echo >&2
        echo "Input closed. Cancelled." >&2
        exit 1
    fi
}

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if ! docker info >/dev/null 2>&1; then
    echo "Docker is unavailable. Start Docker and try again." >&2
    exit 1
fi
if [[ "$(docker inspect --format '{{.State.Running}}' k6 2>/dev/null || true)" != true ]]; then
    echo "The k6 container is not running. Run ./setup-k6custom.sh first." >&2
    exit 1
fi

test_types=("UI Tests (default)" "API Tests")
selected_type=$(show_choice_prompt "Test type:" "${test_types[@]}")
if [[ "$selected_type" == *API* ]]; then
    test_type_folder="API"
    test_type="K6-API"
else
    test_type_folder="UI"
    test_type="K6-UI"
fi

project="quickPizza"
test_type_root="$repo_root/tests/$test_type_folder"
if [[ ! -d "$test_type_root" ]]; then
    printf 'Test folder not found: %s\n' "$test_type_root" >&2
    exit 1
fi

declare -a test_paths=()
declare -a test_names=()
declare -a test_categories=()

if [[ "$test_type_folder" == API ]]; then
    while IFS= read -r test_file; do
        test_paths+=("${test_file#"$test_type_root"/}")
        test_names+=("$(basename "$test_file" .js)")
        test_categories+=("$(basename "$(dirname "$test_file")")")
    done < <(find "$test_type_root" -type f -name '*Test.js' -print | LC_ALL=C sort)
else
    ui_data_file="$test_type_root/quickPizza/data.json"
    if [[ ! -f "$ui_data_file" ]]; then
        printf 'UI test data not found: %s\n' "$ui_data_file" >&2
        exit 1
    fi

    if ! ui_data=$(docker exec k6 jq -er '
        if type == "array" and length > 0 and
            all(.[]; (.path | type == "string") and (.testName | type == "string"))
        then .[] | [.path, .testName] | @tsv
        else error("expected a non-empty array with path and testName")
        end
    ' /tests/UI/quickPizza/data.json); then
        echo "Could not read UI test data from the running k6 container." >&2
        exit 1
    fi
    while IFS=$'\t' read -r path test_name; do
        test_paths+=("$path")
        test_names+=("$test_name")
        test_categories+=("$path")
    done <<< "$ui_data"
fi

test_count=${#test_paths[@]}
if (( test_count == 0 )); then
    printf 'No %s tests found in %s.\n' "$test_type_folder" "$test_type_root" >&2
    exit 1
fi

if [[ "$test_type_folder" == API ]]; then
    scenarios=("1iter" "10iter-1vu" "20iter-1vu" "20iter-5vu (default)" "20iter-10vu" "100iter-1vu" "100iter-5vu" "100iter-10vu" "breakpoint")
else
    scenarios=("1iter-1vu" "20iter-1vu (default)" "10iter-1vu")
fi
selected_scenario=$(show_choice_prompt "Which scenario?" "${scenarios[@]}")
selected_scenario="${selected_scenario% (default)}"

printf '\nAvailable %s tests:\n' "$test_type_folder"
for ((index = 0; index < test_count; index++)); do
    if [[ "$test_type_folder" == API ]]; then
        printf '  %d. %s (%s)\n' "$((index + 1))" "${test_names[$index]}" "${test_categories[$index]}"
    else
        printf '  %d. %s (%s)\n' "$((index + 1))" "${test_names[$index]}" "${test_paths[$index]}"
    fi
done

range_options=("Test all $test_count tests (default)" "Select a range")
range_choice=$(show_choice_prompt "Test range:" "${range_options[@]}")
start_index=1
end_index=$test_count
if [[ "$range_choice" == *range* ]]; then
    start_index=$(read_index "Start index (1-$test_count): " "$test_count")
    end_index=$(read_index "End index ($start_index-$test_count): " "$test_count")
    while (( end_index < start_index )); do
        printf 'End index must be greater than or equal to %s.\n' "$start_index" >&2
        end_index=$(read_index "End index ($start_index-$test_count): " "$test_count")
    done
fi

read_line "Enter release name (default: dev): "
release="${read_value:-dev}"
read_line "Enter buildId (8 digits; Enter generates one): "
build_id="$read_value"
if [[ -z "$build_id" ]]; then
    build_id=$(printf '%08d' "$((RANDOM % 90000000 + 10000000))")
    printf 'Generated buildId: %s\n' "$build_id"
fi
if [[ ! "$build_id" =~ ^[0-9]{8}$ ]]; then
    echo "buildId must be exactly 8 digits." >&2
    exit 1
fi

read_line "Proceed? (Y/N, Enter = Y): "
confirm="$read_value"
if [[ -n "$confirm" && ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 0
fi

selected_count=$((end_index - start_index + 1))
printf '\nReady to run %d %s test(s) with scenario %s.\n' \
    "$selected_count" "$test_type_folder" "$selected_scenario"
printf 'Release: %s | buildId: %s\n' "$release" "$build_id"

declare -a exit_codes=()
failed_count=0
for ((index = start_index - 1; index < end_index; index++)); do
    test_path="${test_paths[$index]}"
    test_name="${test_names[$index]}"
    category="${test_categories[$index]}"
    test_id="$project-$test_name"

    if [[ "$test_type_folder" == API ]]; then
        container_path="/tests/API/$test_path"
        printf '\n[%d/%d] %s (%s)\n' "$((index - start_index + 2))" "$selected_count" "$test_name" "$category"
    else
        container_path="/tests/UI/uiTest.js"
        printf '\n[%d/%d] %s (%s)\n' "$((index - start_index + 2))" "$selected_count" "$test_name" "$test_path"
    fi

    docker_args=(exec -e "SCENARIO=$selected_scenario")
    if [[ "$test_type_folder" == UI ]]; then
        docker_args+=(-e "path=$test_path" -e "testName=$test_name" -e "testType=UI" -e "project=$project")
    fi
    docker_args+=(k6 k6 run "$container_path"
        --tag "testName=$test_name"
        --tag "testid=$test_id"
        --tag "project=$project"
        --tag "testType=$test_type"
        --tag "release=$release"
        --tag "buildId=$build_id")

    if docker "${docker_args[@]}"; then
        exit_codes+=(0)
    else
        exit_code=$?
        exit_codes+=("$exit_code")
        ((failed_count += 1))
        if [[ "$test_type_folder" == API ]]; then
            printf '%s\n' "${RED}FAILED: $test_name ($category), exit $exit_code${NC}"
        else
            printf '%s\n' "${RED}FAILED: $test_name ($test_path), exit $exit_code${NC}"
        fi
    fi
done

printf '\n==== TEST SUMMARY ====\n'
if (( failed_count > 0 )); then
    printf '%s\n' "${RED}$failed_count of $selected_count test(s) failed.${NC}"
    exit 1
fi
printf '%s\n' "${GREEN}All $selected_count test(s) passed.${NC}"
