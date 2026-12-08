# Cubot Note 60 Audio Fix — Magisk Module

## Problem
Audio for most apps cuts out 1–2 seconds after playback starts on the Cubot Note 60 (Unisoc UMS9230, Android 16).

## Root Cause Analysis

Multiple issues compound to cause audio cutout on the Unisoc UMS9230 platform:

1. **Compressed offload DSP failure**: The `compressed_offload` output path routes audio through the DSP for hardware decoding. The DSP can't sustain decoding — the initial PCM buffer plays, then the DSP stalls and audio stops.

2. **Sample rate mismatch**: The audio policy declares only 48kHz support, but apps play 44.1kHz content. AudioFlinger denies the `AUDIO_OUTPUT_FLAG_FAST` flag due to the mismatch (`hasFastMixer=0`), causing fallback to unstable paths.

3. **Insufficient PCM buffers**: The `fast-playback` buffer was only 20ms (period_size=480, period_count=2), causing underruns on any scheduling delay.

4. **Bluetooth audio offload**: The ODM audio policy override pulls in the full BT config with A2DP compressed offload instead of the `disable_offload` variant.

## What the Module Does (v1.2)

| File | Change |
|------|--------|
| `system/vendor/etc/primary_audio_policy_configuration.xml` | Removes `compressed_offload` and `fast output` mixPorts. Adds 44.1kHz support to primary, deep_buffer, and mmap outputs. Strips broken paths from all routes. |
| `system/vendor/etc/audio_platform_config.xml` | Increases PCM buffers: FAST 20ms→80ms, MMAP 10ms→40ms. Adds 44.1kHz PCM config for fast playback. |
| `system/odm/etc/audio_policy_configuration.xml` | Switches BT include to `bluetooth_audio_policy_configuration_disable_offload.xml` |
| `system.prop` | Sets `audio.offload.disable=1`, `aaudio.mmap_policy=1`, `audio.deep_buffer.media=1`, `audio.hw.standby.timeout=5000` |
| `service.sh` | Runtime reinforcement: sets properties via `resetprop` and restarts `audioserver` after boot |

## Installation

1. The zip is at `/storage/emulated/0/Download/cubot-note60-audio-fix-v1.2.zip` on the device
2. Open **Magisk** → **Modules** → **Install from storage** → select the zip
3. **Reboot**
4. Test audio in any app (music player, YouTube, system sounds, etc.)

## Uninstallation

Remove the module from Magisk Manager and reboot. Original files are untouched.

## Technical Details

- **Device**: Cubot NOTE 60
- **SoC**: Unisoc UMS9230 (T820)
- **Android**: 16
- **Audio codec**: SC2730
- **Smart PA**: Awinic AW883XX (dual, `aw_dev_0` + `aw_dev_1`)
- **SND card**: `sprdphone-sc2730`

## Troubleshooting

If audio still cuts out after installing v1.2:
1. Check Magisk logs: `su -c 'logcat | grep -i audio'`
2. Verify the module is active: `su -c 'cat /data/adb/modules/cubot_audio_fix/module.prop'`
3. Try a different audio app to isolate the issue
4. Check for Awinic PA errors: `su -c 'dmesg | grep -i awinic'`

## Version History

- **v1.0**: Initial release — removed compressed offload, fixed BT policy
- **v1.1**: Increased PCM buffer sizes (20ms→80ms for fast playback)
- **v1.2**: Disabled fast output path, added 44.1kHz support, increased standby timeout
