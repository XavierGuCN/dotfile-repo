### Synopsys License File
# Synopsys License Environment
export Synopsys_DIR=/opt/synopsys
export SNPSLMD_LICENSE_FILE=27080@xavier-p16-fedora
export LM_LICENSE_FILE=$Synopsys_DIR/lic/synopsys.WirelessLAN.lic
# Follow the last server selection in newly opened terminals.
if [[ -r /etc/systemd/system/synopsys-license.service.d/50-license.conf ]]; then
    _synopsys_selected=$(awk '/^ExecStart=.+ -c / {print $NF}' /etc/systemd/system/synopsys-license.service.d/50-license.conf)
    case "$_synopsys_selected" in
        "$Synopsys_DIR/lic/synopsys.WirelessLAN.lic"|"$Synopsys_DIR/lic/synopsys.USBWiredLAN.lic")
            export LM_LICENSE_FILE="$_synopsys_selected" ;;
    esac
    unset _synopsys_selected
fi

# Manage the existing system service, avoiding duplicate manual daemons.
alias lmg_start='sudo systemctl start synopsys-license.service'
alias lmg_stop='sudo systemctl stop synopsys-license.service'
alias lmg_check='/opt/synopsys/scl/2025.03/linux64/bin/lmutil lmstat -c 27080@xavier-p16-fedora'

# Usage: lmg_restart [wifi|wired|/absolute/path/to/license.lic]
# With no argument, use LM_LICENSE_FILE (a single local file, not port@host).
# A systemd drop-in selects the actual file, including on the next boot.
lmg_restart() {
    if (( $# > 1 )); then
        printf '%s\n' 'Usage: lmg_restart [wifi|wired|/path/to/license.lic]' >&2
        return 2
    fi
    local selected=${1:-${LM_LICENSE_FILE:-$Synopsys_DIR/lic/synopsys.WirelessLAN.lic}}
    local dropin
    local server_name server_id server_port server_count address matched=0
    case "$selected" in
        wifi) selected=$Synopsys_DIR/lic/synopsys.WirelessLAN.lic ;;
        wired) selected=$Synopsys_DIR/lic/synopsys.USBWiredLAN.lic ;;
        -h|--help)
            printf '%s\n' 'Usage: lmg_restart [wifi|wired|/path/to/license.lic]' \
                'Without an argument, select the local file in LM_LICENSE_FILE.'
            return 0 ;;
    esac
    case "$selected" in
        /opt/synopsys/lic/synopsys.WirelessLAN.lic|/opt/synopsys/lic/synopsys.USBWiredLAN.lic) ;;
        *) printf '%s\n' 'Select wifi, wired, or the corresponding file under /opt/synopsys/lic/.' >&2; return 2 ;;
    esac
    if [[ ! -f "$selected" || ! -r "$selected" ]]; then
        printf 'License file missing or unreadable: %s\nUse lmg_restart wifi or lmg_restart wired.\n' "$selected" >&2
        return 2
    fi
    selected=$(readlink -f -- "$selected") || return
    server_count=$(awk '$1 == "SERVER" {n++} END {print n+0}' "$selected")
    read -r server_name server_id server_port < <(awk '$1 == "SERVER" {gsub(/\r/, ""); print $2, $3, $4; exit}' "$selected")
    if [[ "$server_count" != 1 || "$server_name" != xavier-p16-fedora || "$server_port" != 27080 || ! "$server_id" =~ ^[[:xdigit:]]{12}$ ]]; then
        printf '%s\n' 'Expected one SERVER line for xavier-p16-fedora, port 27080, and a MAC HostID.' >&2
        return 2
    fi
    for address in /sys/class/net/*/address; do
        read -r address < "$address" || continue
        address=${address//:/}
        if [[ ${address,,} == ${server_id,,} ]]; then matched=1; break; fi
    done
    if (( ! matched )); then
        printf 'Required network adapter HostID %s is absent; license selection unchanged.\n' "$server_id" >&2
        return 1
    fi
    case "$selected" in
        /opt/synopsys/lic/synopsys.WirelessLAN.lic|/opt/synopsys/lic/synopsys.USBWiredLAN.lic) ;;
        *) printf '%s\n' 'License must resolve to one of the two configured files.' >&2; return 2 ;;
    esac
    dropin=$(mktemp /tmp/synopsys-license.XXXXXX) || return
    printf '[Service]\nExecStart=\nExecStart=/opt/synopsys/scl/2025.03/linux64/bin/lmgrd -z -c %s\nExecReload=\nExecReload=/opt/synopsys/scl/2025.03/linux64/bin/lmutil lmreread -c %s\n' "$selected" "$selected" > "$dropin"
    if ! sudo install -D -o root -g root -m 0644 -- "$dropin" /etc/systemd/system/synopsys-license.service.d/50-license.conf; then
        rm -f -- "$dropin"
        return 1
    fi
    rm -f -- "$dropin"
    sudo systemctl daemon-reload || return
    sudo systemctl restart synopsys-license.service || return
    export LM_LICENSE_FILE="$selected"
    export SNPSLMD_LICENSE_FILE=27080@xavier-p16-fedora
    printf 'Selected: %s\nRestart requested. License readiness may take 1-2 minutes.\nRun lmg_check to confirm BOTH lmgrd and snpslmd are UP.\n' "$selected"
}

### SCL
export SCL_VERSION=2025.03
export SCL_HOME=$Synopsys_DIR/scl/$SCL_VERSION/linux64
export PATH=$PATH:$SCL_HOME/linux64/bin

### VCS
export VCS_HOME=$Synopsys_DIR/vcs/Y-2026.03-SP2
export PATH=$VCS_HOME/bin:$PATH

### Verdi
export VERDI_HOME=$Synopsys_DIR/verdi/Y-2026.03-SP2
export PATH=$VERDI_HOME/bin:$PATH

### DC
export DC_HOME=$Synopsys_DIR/syn/Y-2026.03-SP2
export PATH=$DC_HOME/bin:$PATH

### Synplify
export SYNPLIFY_HOME=$Synopsys_DIR/fpga/Y-2026.09
export PATH=$SYNPLIFY_HOME/bin:$PATH

### Formality
export FORMALITY_HOME=$Synopsys_DIR/fm/Y-2026.03-SP2
export PATH=$FORMALITY_HOME/bin:$PATH

### VC Static
export VC_STATIC_HOME=$Synopsys_DIR/vc_static/Y-2026.03-SP2
export PATH=$VC_STATIC_HOME/bin:$PATH

vc_static_shell() {
    # Fedora 45 systemd initialization deadlocks with Verdi's allocator.
    # VC Static clears LD_PRELOAD, so use a private compatibility library path.
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none \
        LD_LIBRARY_PATH="$HOME/.local/lib/vcstatic-compat${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
        command "$VC_STATIC_HOME/bin/vc_static_shell" "$@"
}

# Convenient name matching the product directory.
vc_static() {
    vc_static_shell "$@"
}


# GUI compatibility for Fedora KDE/Wayland (validated 2026-10-04).
# Keep these overrides local to Synopsys processes.
design_vision() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none command "$DC_HOME/bin/design_vision" "$@"
}

dc_shell() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none command "$DC_HOME/bin/dc_shell" "$@"
}

verdi() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none \
        LD_PRELOAD="/lib64/libsystemd.so.0${LD_PRELOAD:+:$LD_PRELOAD}" \
        command "$VERDI_HOME/bin/verdi" "$@"
}

# Use system HarfBuzz to match Fedora's FreeType library.
# Use a neutral Qt theme: KDE dark text colors conflict with fixed white panels.
# Default to 2x scaling; override per launch with SYNPLIFY_GUI_SCALE=1.5.
synplify_base() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none \
        QT_AUTO_SCREEN_SCALE_FACTOR=0 QT_SCREEN_SCALE_FACTORS= \
        QT_SCALE_FACTOR="${SYNPLIFY_GUI_SCALE:-2}" \
        QT_QPA_PLATFORMTHEME=generic QT_STYLE_OVERRIDE=Fusion \
        XDG_CURRENT_DESKTOP=Generic \
        LD_PRELOAD="/lib64/libharfbuzz.so.0${LD_PRELOAD:+:$LD_PRELOAD}" \
        command "$SYNPLIFY_HOME/bin/synplify_base" "$@"
}

synplify_elite() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none \
        QT_AUTO_SCREEN_SCALE_FACTOR=0 QT_SCREEN_SCALE_FACTORS= \
        QT_SCALE_FACTOR="${SYNPLIFY_GUI_SCALE:-2}" \
        QT_QPA_PLATFORMTHEME=generic QT_STYLE_OVERRIDE=Fusion \
        XDG_CURRENT_DESKTOP=Generic \
        LD_PRELOAD="/lib64/libharfbuzz.so.0${LD_PRELOAD:+:$LD_PRELOAD}" \
        command "$SYNPLIFY_HOME/bin/synplify_elite" "$@"
}

synplify_apex() {
    QT_QPA_PLATFORM=xcb QT_XCB_GL_INTEGRATION=none \
        QT_AUTO_SCREEN_SCALE_FACTOR=0 QT_SCREEN_SCALE_FACTORS= \
        QT_SCALE_FACTOR="${SYNPLIFY_GUI_SCALE:-2}" \
        QT_QPA_PLATFORMTHEME=generic QT_STYLE_OVERRIDE=Fusion \
        XDG_CURRENT_DESKTOP=Generic \
        LD_PRELOAD="/lib64/libharfbuzz.so.0${LD_PRELOAD:+:$LD_PRELOAD}" \
        command "$SYNPLIFY_HOME/bin/synplify_apex" "$@"
}
