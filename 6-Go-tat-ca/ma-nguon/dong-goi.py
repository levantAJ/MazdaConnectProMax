#!/usr/bin/env python3
"""Builds Mazda-Go-tat-ca.zip. The four uninstallers come from the packs' own zips; the only
edits are below: no restart and no dialog of their own, and the HUD's uninstaller can be run
again after the power was lost half way (the original then refuses for ever). An edit that does not fit exactly once
stops the build."""
import hashlib, io, os, sys, zipfile
here = os.path.dirname(os.path.abspath(__file__))
top = os.path.dirname(os.path.dirname(here))
def pack(p, name="run.sh"):
    with zipfile.ZipFile(os.path.join(top, p)) as z: return z.read(name).decode()
def edit(text, *pairs):
    for old, new in pairs:
        assert text.count(old) == 1, (text.count(old), old)
        text = text.replace(old, new)
    return text
menu = edit(pack("4-HUD-menu-ban-2/Mazda-HUD-menu-2.zip"),
    ("show() {\n", "show() {\n    return 0      # go-tat-ca: run.sh shows the dialogs\n"),
    ('    show --info "$1\\\\nKhoi dong lai sau 5 giay..."\n    sync\n    sleep 5\n    reboot\n', "    sync           # go-tat-ca: run.sh restarts the car\n"))
cpu = edit(pack("0-goi-goc-da-cai/4-CPU-Optimizer/cmu_service_optimizer.zip"),
    ("reboot_cmu() {\n    sync || fail 'Could not sync the configuration. Reboot was not requested.'\n    report \"$1\"\n",
     "reboot_cmu() {\n    sync || fail 'Could not sync the configuration. Reboot was not requested.'\n    report \"$1\"\n    return 0       # go-tat-ca: run.sh restarts the car\n"))
hud = edit(pack("5-Go-sach-HUD/Mazda-HUD-goc-sua-nut-go.zip"),
    # a file that already is what it should become was put back by a run that was cut short
    ('    : > "$work/verified"\n', '    : > "$work/verified"\n    : > "$work/changed"\n'),
    ("""                [ "$(current_fingerprint "$dest")" = "$expected" ] ||
                    fail "File changed after installation: /$relative. Uninstall stopped."
""", """                [ "$(current_fingerprint "$dest")" = "$expected" ] ||
                    printf '%s\\n' "$relative" >> "$work/changed"
"""),
    # the service files first: from then on the car calls nothing of the HUD
    ("""        END { for (i=1; i<=NR; i++) if (last[key[i]]==i) print line[i] }' \\
""", """        END { for (sm=1; sm>=0; sm--) for (i=1; i<=NR; i++)
                if (last[key[i]]==i && (index(key[i], "jci/sm/") == 1) == sm) print line[i] }' \\
"""),
    ("""    while IFS='|' read -r mode payload relative; do
        plan "$mode" "$payload" "$relative"
""", """    while IFS='|' read -r mode payload relative; do
        if listed "$relative" "$work/changed"; then
            dest=$(file_dest "$relative")
            if [ "$mode" = restore ]; then
                regular "$dest" && cmp -s "$payload" "$dest"
            else
                [ ! -e "$dest" ] && [ ! -L "$dest" ]
            fi || fail "File changed after installation: /$relative. Uninstall stopped."
        fi
    done < "$work/restore-final"
    while IFS='|' read -r mode payload relative; do
        plan "$mode" "$payload" "$relative"
"""),
    ("notify() {\n", "notify() {\n    return 0      # go-tat-ca: run.sh shows the dialogs\n"),
    ("printf '%s Rebooting in 5 seconds.\\n' \"$summary\"\nsleep 5\ndismiss_dialog\n", "printf '%s\\n' \"$summary\"\n"),
    ("step='rebooting the CMU'\nsync\nreboot || fail \"$summary Reboot the CMU manually.\"\n", "sync           # go-tat-ca: run.sh restarts the car\n"))
disc = edit(pack("0-goi-goc-da-cai/3-An-canh-bao/no-more-disclaimer.zip"),
    ('show_success "$result Rebooting in 5 seconds."\nsleep 5 || fail "Reboot countdown interrupted."\nreboot && exit 0\n'
     if pack("0-goi-goc-da-cai/3-An-canh-bao/no-more-disclaimer.zip").endswith("\n") else
     'show_success "$result Rebooting in 5 seconds."\nsleep 5 || fail "Reboot countdown interrupted."\nreboot && exit 0',
     'show_success "$result"\nexit 0      # go-tat-ca: run.sh restarts the car\n'))
with zipfile.ZipFile(os.path.join(top, "4-HUD-menu-ban-2/Mazda-HUD-menu-2.zip")) as z:
    up = [n for n in z.namelist() if n.endswith(".up")][0]
files = [("jci-autoupdate", ""), (up, ""), ("run.sh", open(os.path.join(here, "run.sh")).read()),
         ("go/menu.sh", menu), ("go/cpu.sh", cpu), ("go/hud.sh", hud), ("go/disc.sh", disc)]
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(here), "Mazda-Go-tat-ca.zip")
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for name, text in files:
        i = zipfile.ZipInfo(name, (2026, 12, 28, 10, 0, 0)); i.external_attr = 0o755 << 16; i.compress_type = zipfile.ZIP_DEFLATED
        z.writestr(i, text)
print(out, hashlib.sha256(open(out, "rb").read()).hexdigest())
