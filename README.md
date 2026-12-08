# Cubot Note 60 Audio Fix - Magisk Module

## Problem
Audio for most apps cuts out 1–2 seconds after playback starts on the Cubot Note 60 (Unisoc UMS9230, Android 16).

## Root Cause Analysis

The primary root cause is a **device reference counting bug in the Unisoc audio HAL** (`audio_hw_stream`). When multiple output streams share the speaker device, stopping one stream incorrectly shuts down the Awinic AW883XX speaker amplifiers even though other streams are still active.

### Detailed Timeline (from kernel + HAL logs)

```
[+0.0s]  asm_start_output_stream: primary-playback → Awinic PAs start
[+0.1s]  asm_start_output_stream: deep-buffer-playback → PAs already active
[+6.5s]  asm_out_standby: primary-playback → HAL stops primary stream
[+6.5s]  asm_stop_output_stream: primary-playback
[+6.5s]  "Awinic reset" → PAs shut down despite deep-buffer still running!
[+6.5s]  aw883xx_mute: mute state=1 → SILENCE
```

The HAL calls `Awinic reset` and `aw883xx_shutdown` on the speaker PAs when the primary stream stops, even though `out_app_scene_ref_cnt(1)` shows deep-buffer is still using the device.

### Contributing Issues

1. **Compressed offload DSP failure**: The `compressed_offload` output path routes audio through the DSP for hardware decoding. The DSP can't sustain decoding on this device.

2. **Sample rate mismatch**: The audio policy originally declared only 48kHz, but apps play 44.1kHz content. AudioFlinger denies `AUDIO_OUTPUT_FLAG_FAST` (`hasFastMixer=0`), causing fallback to unstable paths.

3. **Insufficient PCM buffers**: The `fast-playback` buffer was only 20ms (period_size=480, period_count=2), causing underruns on any scheduling delay.

4. **Bluetooth audio offload**: The ODM audio policy override pulls in the full BT config with A2DP compressed offload instead of the `disable_offload` variant.

## What the Module Does (v1.5)

| File | Change |
|------|--------|
| `system/vendor/etc/primary_audio_policy_configuration.xml` | Removes `compressed_offload`, `fast output`, and `deep_buffer` mixPorts. Adds 44.1kHz support to primary and mmap outputs. All routes use only `primary output` - eliminates the multi-stream PA shutdown bug. |
| `system/vendor/etc/audio_platform_config.xml` | Increases primary PCM buffer: 20ms → 160ms (period_size=1920, period_count=8). Adds 44.1kHz PCM config. |
| `system/odm/etc/audio_policy_configuration.xml` | Switches BT include to `bluetooth_audio_policy_configuration_disable_offload.xml` |
| `system.prop` | Disables offload, MMAP exclusive, sets deep_buffer media flag, 10s standby timeout, audio wakelock |
| `service.sh` | Runtime reinforcement: `resetprop`, acquires `audio_wakelock`, restarts `audioserver` after boot |

## Installation

1. The zip is at `/storage/emulated/0/Download/cubot-note60-audio-fix-v1.5.zip` on the device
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
- **Smart PA**: Awinic AW883XX (dual, `aw_dev_0` @ i2c 4-0035 + `aw_dev_1` @ i2c 4-0034)
- **SND card**: `sprdphone-sc2730`
- **Audio HAL**: Unisoc `audio_hw_stream` (vendor HAL)
- **Kernel modules**: `snd_soc_sprd_pa_aw883xx`, `snd_soc_sprd_vbc_v4`, `sprd_platform_pcm_routing`

## Troubleshooting

1. Check audio HAL logs: `su -c 'logcat | grep -E "asm_|audio_hw|awinic"'`
2. Verify module is active: `su -c 'cat /data/adb/modules/cubot_audio_fix/module.prop'`
3. Check kernel PA status: `su -c 'dmesg | grep -i awinic'`
4. Run diagnostic script: `su -c 'sh /sdcard/Download/audio-diag.sh'`
5. Check Awinic calibration errors (`cali_re:0 out of range`) are cosmetic - PAs still work without calibration

## Version History

- **v1.0**: Removed compressed offload, fixed BT policy → audio still cut out
- **v1.1**: Increased PCM buffers 20ms→80ms → audio still cut out
- **v1.2**: Disabled fast output, added 44.1kHz, increased standby timeout → audio still cut out
- **v1.3**: Buffers 160-320ms, aggressive power management, audio wakelock → audio still cut out
- **v1.4**: Merged primary+deep_buffer into single output → **no audio at all** (HAL couldn't route)
- **v1.5**: Removed deep_buffer entirely - single output stream eliminates PA shutdown conflict
