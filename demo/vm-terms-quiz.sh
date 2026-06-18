#!/usr/bin/env bash
set -euo pipefail

show_answers="false"
case "${1:-}" in
    --answers|answers)
        show_answers="true"
        ;;
esac

prompts=(
    "Which contain level is WSL closest to in the current taxonomy?"
    "Which command should show only engines available on the host by default?"
    "What is the safe discovery order?"
    "Which layer should install Docker or Podman without hiding the command from the user?"
    "What does the lazy loader do?"
)

choices=(
    "0: process environment | 2: container/service boundary | 5: policy transport overlay"
    "contain list engine | contain list engine verbose | contain check --all"
    "install first, scan later | breadth-first engines, then consented target scan | enter every target automatically"
    "setup engine flow | status command | events viewer"
    "mutates global PATH | defines contain for the current shell/profile | creates a VM"
)

answers=(
    "2"
    "contain list engine"
    "breadth-first engines, then consented target scan"
    "setup engine flow"
    "defines contain for the current shell/profile"
)

why=(
    "WSL gives a reusable Linux workspace boundary on Windows, so contain treats it as level 2."
    "The default list is user-facing. Verbose mode is for audit and planned/missing adapters."
    "contain should expose existing powers first and ask before deeper target inspection or setup."
    "Engine setup should explain the source, show the installer command, ask consent, then verify."
    "The lazy loader is the low-trust bootstrap: dot-source one inspectable file."
)

echo "contain VM terms quiz"
echo

score=0
for i in "${!prompts[@]}"; do
    n=$((i + 1))
    echo "$n. ${prompts[$i]}"
    IFS='|' read -r -a parts <<< "${choices[$i]}"
    for choice in "${parts[@]}"; do
        choice="${choice#"${choice%%[![:space:]]*}"}"
        echo "   - $choice"
    done

    if [ "$show_answers" = "true" ]; then
        echo "   answer: ${answers[$i]}"
        echo "   why: ${why[$i]}"
        echo
        continue
    fi

    printf "   answer: "
    read -r reply
    if [ "${reply,,}" = "${answers[$i],,}" ]; then
        echo "   ok"
        score=$((score + 1))
    else
        echo "   answer: ${answers[$i]}"
    fi
    echo "   why: ${why[$i]}"
    echo
done

if [ "$show_answers" != "true" ]; then
    echo "score: $score/${#prompts[@]}"
fi
