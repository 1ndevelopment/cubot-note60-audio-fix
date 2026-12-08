SKIPUNZIP=0

# Verify device
if [ "$(getprop ro.product.model)" != "NOTE 60" ]; then
    ui_print "WARNING: This module is designed for Cubot NOTE 60"
    ui_print "Current device: $(getprop ro.product.brand) $(getprop ro.product.model)"
    ui_print "Installing anyway..."
fi

# Set permissions
set_perm_recursive $MODPATH 0 0 0755 0644

ui_print "Audio fix applied: compressed offload disabled"
ui_print "Reboot to activate."
