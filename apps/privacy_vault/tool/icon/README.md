# App icon

Calculator-disguise icon matching the CalcSafe mobile logo.

Regenerate everything after editing `make_icon.swift` (macOS only):

```bash
cd apps/privacy_vault
swift tool/icon/make_icon.swift tool/icon          # icon_mac_1024.png, icon_full_1024.png
A=macos/Runner/Assets.xcassets/AppIcon.appiconset
for n in 16 32 64 128 256 512 1024; do sips -z $n $n tool/icon/icon_mac_1024.png --out $A/app_icon_$n.png; done
sips -z 512 512 tool/icon/icon_full_1024.png --out assets/icon/app_icon.png      # Linux window icon
# Windows: windows/runner/resources/app_icon.ico = PNG-embedded ICO with
# 16,20,24,32,40,48,64,96,128,256 px resized from icon_full_1024.png.
```

- `icon_mac_1024.png`: Apple macOS grid (824 px body, 100 px inset, shadow). Mac App Store icon.
- `icon_full_1024.png`: full-bleed. Microsoft Store / Linux / Snap / Flathub (resize as needed).
