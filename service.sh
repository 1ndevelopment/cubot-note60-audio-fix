#!/system/bin/sh
# Wait for boot to complete
while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 1
done

# Force disable audio offload at runtime
resetprop -n audio.offload.disable 1 2>/dev/null
resetprop -n persist.audio.offload.disable 1 2>/dev/null
resetprop -n persist.audio.hal.standby.disable 1 2>/dev/null

# Acquire audio wakelock to prevent suspend
echo "audio_wakelock" > /sys/power/wake_lock 2>/dev/null

# Restart audioserver to pick up new policy
setprop ctl.restart audioserver

# Keep running to maintain wakelock
while true; do
    sleep 300
    echo "audio_wakelock" > /sys/power/wake_lock 2>/dev/null
done
