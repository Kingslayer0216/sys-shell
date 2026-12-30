#!/usr/bin/env bash
# sys-shell capture: screenshots and screen recordings.
#
#   capture.sh snip   region|window|screen|all   [edit]
#   capture.sh snip   output <monitor>           (one named monitor, e.g. DP-1: the quick game snip)
#   capture.sh record region|window|screen       [pc] [mic]
#
# Snips go to ~/Pictures/Screenshots and the clipboard ("edit" opens satty first).
# Recordings go to ~/Videos/Screencasts. Stop one with SIGINT (Ctrl+C), which saves it.
# Escape while picking a region or window cancels (exit 1).
set -euo pipefail

# No input from whoever started us. slurp reads boxes from stdin when it isn't a
# terminal, and the shell's pipe never closes: slurp would wait on it forever, invisibly.
exec < /dev/null

action=${1:-}
target=${2:-}
monitor=${3:-}                  # only for "output"
shift 2 || true
opts=" $* "                     # the rest, e.g. " edit " or " pc mic "

pics=$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")
vids=$(xdg-user-dir VIDEOS 2>/dev/null || echo "$HOME/Videos")
shots="$pics/Screenshots"
casts="$vids/Screencasts"
mkdir -p "$shots" "$casts"
stamp=$(date +%Y-%m-%d_%H-%M-%S)

# --- Helpers ---

focused_monitor()
{
    hyprctl -j monitors | jq -r '.[] | select(.focused) | .name'
}

# Boxes of the windows visible right now (on every monitor's active workspace), for slurp
window_boxes()
{
    local shown
    shown=$(hyprctl -j monitors | jq '[.[].activeWorkspace.id]')
    hyprctl -j clients | jq -r --argjson shown "$shown" \
        '.[] | select(.workspace.id as $id | $shown | index($id)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"'
}

# Let the user pick a region or window. $1 = how slurp prints it.
# Colors: dim the screen so it's clear slurp is waiting, orange box like the HUD
pick()
{
    local look=(-b "#0b0d1288" -c "#ff6a00ff" -s "#ff6a0022" -w 2)
    case $target in
        region) slurp "${look[@]}" -f "$1" ;;
        window) window_boxes | slurp "${look[@]}" -r -f "$1" ;;     # -r: only the boxes given
    esac
}

# --- Snip ---

if [ "$action" = snip ]; then
    file="$shots/$stamp.png"
    case $target in
        region|window) geo=$(pick "%x,%y %wx%h") || exit 1
                       grim -g "$geo" "$file" ;;
        screen)        grim -o "$(focused_monitor)" "$file" ;;
        all)           grim "$file" ;;
        output)        grim -o "$monitor" "$file" ;;
        *)             echo "snip: unknown target '$target'" >&2; exit 2 ;;
    esac

    if [[ $opts == *" edit "* ]] && command -v satty >/dev/null; then
        # The editor: draw, crop, arrows... Save writes over the snip, copy puts it on the clipboard
        satty --filename "$file" --output-filename "$file" --copy-command wl-copy --early-exit
    else
        wl-copy < "$file"
    fi
    notify-send -a "CAPTURE" -i "$file" "SNIP SAVED" "$(basename "$file") · copied to clipboard"
    exit 0
fi

# --- Record ---

if [ "$action" = record ]; then
    file="$casts/$stamp.mp4"
    case $target in
        region|window) region=$(pick "%wx%h+%x+%y") || exit 1      # gpu-screen-recorder's format
                       where=(-w region -region "$region") ;;
        screen)        where=(-w "$(focused_monitor)") ;;
        *)             echo "record: use region, window or screen" >&2; exit 2 ;;
    esac

    # PC audio and/or mic, merged into one track
    sources=()
    [[ $opts == *" pc "* ]]  && sources+=(default_output)
    [[ $opts == *" mic "* ]] && sources+=(default_input)
    audio=()
    if [ ${#sources[@]} -gt 0 ]; then
        audio=(-a "$(IFS='|'; echo "${sources[*]}")")
    fi

    echo "$file"                # the shell reads this to know where the video goes
    exec gpu-screen-recorder "${where[@]}" -f 60 "${audio[@]}" -o "$file"
fi

echo "usage: capture.sh snip|record <target> [options]" >&2
exit 2
