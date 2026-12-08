#!/usr/bin/env bash
set -euo pipefail

CONF_DIR="${CONF_DIR:-/azerothcore/env/dist/etc}"
LOGS_DIR="${LOGS_DIR:-/azerothcore/env/dist/logs}"

if ! touch "$CONF_DIR/.write-test" || ! touch "$LOGS_DIR/.write-test"; then
    cat <<EOF
===== WARNING =====
The current user doesn't have write permissions for
the configuration dir ($CONF_DIR) or logs dir ($LOGS_DIR).
It's likely that services will fail due to this.

This is usually caused by cloning the repository as root,
so the files are owned by root (uid 0).

To resolve this, you can set the ownership of the
configuration directory with the command on the host machine.
Note that if the files are owned as root, the ownership must
be changed as root (hence sudo).

$ sudo chown -R $(id -u):$(id -g) /path/to$CONF_DIR /path/to$LOGS_DIR

Alternatively, you can set the DOCKER_USER environment
variable (on the host machine) to "root", though this
isn't recommended.

$ DOCKER_USER=root docker-compose up -d
====================
EOF
fi

[[ -f "$CONF_DIR/.write-test" ]] && rm -f "$CONF_DIR/.write-test"
[[ -f "$LOGS_DIR/.write-test" ]] && rm -f "$LOGS_DIR/.write-test"

# Copy all default config files to env/dist/etc if they don't already exist
# -r == recursive
# -n == no clobber (don't overwrite)
# -v == be verbose
cp -rnv /azerothcore/env/ref/etc/* "$CONF_DIR"

CONF="$CONF_DIR/$ACORE_COMPONENT.conf"
CONF_DIST="$CONF_DIR/$ACORE_COMPONENT.conf.dist"

# Copy the "dist" file to the "conf" if the conf doesn't already exist
if [[ -f "$CONF_DIST" ]]; then
    cp -vn "$CONF_DIST" "$CONF"
else
    touch "$CONF"
fi

echo "Starting $ACORE_COMPONENT..."

# Run the service under gdb in batch mode, when GDB_ENABLED=1. A fault then stops in the debugger
# instead of taking the process down, and the dump it writes has what an in-process crash record
# cannot: the faulting thread's frames with their arguments and locals, its registers, and every
# other thread's backtrace. It is off by default, because a debugger also costs memory and holds a
# stopped process where a realm wants a fast restart, so a view turns it on for itself in its own
# worldserver.env.
#
# A crash under gdb is the debugger's, not mod-crash-report's: gdb stops the process before the
# module's handler runs, so the dump replaces the in-process record for that crash. Both cannot
# describe the same fault without one of them describing the wrong thing.
#
# GDB_CRASHES_DIR is where the dump goes. The image mounts this realm's crash directory there, so a
# dump and a crash record are read from one place on the host.
launch_under_gdb() {
    local crashes="${GDB_CRASHES_DIR:-$LOGS_DIR/crash}"
    local binary="$1"
    shift
    local stamp
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    local script="$crashes/.gdb-run.conf"
    local dump="$crashes/gdb-$stamp.txt"

    install -d -m 0775 "$crashes" 2>/dev/null || true
    if ! : > "$dump" 2>/dev/null; then
        echo "gdb: cannot write $dump, a crash will leave no dump" >&2
    fi

    # `handle ... nostop noprint pass` is the part that matters for the realm: SIGTERM is the
    # worldserver's save-and-kick path, and a debugger that stops on it turns every `docker stop`
    # into a hard kill after the grace period.
    #
    # The faulting thread comes first and in full, because that is the one a person reads: its
    # frames, its arguments and its locals. Every other thread follows without locals, since a
    # sleeping thread's locals are noise and a `bt full` of thirty of them is megabytes of it.
    {
        echo "set pagination off"
        echo "set confirm off"
        echo "set print thread-events off"
        echo "set print frame-arguments all"
        echo "set print elements 64"
        echo "set print repeats 5"
        echo "set logging file $dump"
        echo "set logging enabled on"
        for signal_name in SIGTERM SIGINT SIGHUP SIGPIPE SIGALRM SIGCHLD SIGUSR1 SIGUSR2; do
            echo "handle $signal_name nostop noprint pass"
        done
        if [ "$#" -gt 0 ]; then
            printf 'set args %s\n' "$*"
        fi
        cat <<'GDB'
run
if $_inferior_thread_count > 0
  echo \n=== the thread that faulted: frames, arguments and locals ===\n
  bt full
  echo \n=== that thread's registers ===\n
  info registers
  echo \n=== the signal ===\n
  p $_siginfo
  echo \n=== every thread, frames only ===\n
  info threads
  thread apply all bt
end
GDB
    } > "$script"

    # The signal that stops a realm has to reach the server, and it cannot: SIGTERM goes to PID 1,
    # which is this script, and gdb in front would take it and kill the inferior instead. That
    # turns every `docker stop` into a hard kill, which is the one thing the 180 second grace
    # period exists to prevent. So gdb runs in the background and the trap hands the signal to the
    # server's own process, which then saves and kicks its players as it always did.
    gdb -q -x "$script" --batch "$binary" &
    GDB_PID=$!

    forward_stop() {
        local entry pid ppid
        for entry in /proc/[0-9]*; do
            pid=${entry#/proc/}
            [ "$pid" = "$$" ] && continue
            ppid=$(awk '/^PPid:/{print $2; exit}' "$entry/status" 2>/dev/null)
            [ "$ppid" = "$GDB_PID" ] && kill -TERM "$pid" 2>/dev/null
        done
    }
    trap forward_stop TERM INT

    echo "Starting $binary under gdb; a crash dump lands in $dump"

    # `wait` returns as soon as a trapped signal arrives, with 128 plus that signal, while gdb and
    # the server are still working: the signal is forwarded above and the shutdown has to be
    # waited out, not turned into this script's own exit status.
    status=0
    while :; do
        wait "$GDB_PID" && status=0 || status=$?
        if [ "$status" -gt 128 ] && kill -0 "$GDB_PID" 2>/dev/null; then
            continue
        fi
        break
    done
    exit "$status"
}

if [ "${GDB_ENABLED:-0}" = "1" ]; then
    launch_under_gdb "$@"
fi

exec "$@"
