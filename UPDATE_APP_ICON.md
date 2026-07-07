# How to Update App Icon for Smiley Toothy

## Current Status
- ✅ App name updated to "Smiley Toothy" on all platforms
- ✅ App icon design created: `assets/icons/app_icon.png`
- ✅ iOS icons already in place
- ✅ macOS icons already in place
- ✅ Windows icon already in place
- ⚠️ Android icons need to be updated

## Steps to Update Android Icons

### 1. Resize app_icon.png for Android
You need to create multiple sizes of the icon:

**Required Android Icon Sizes:**
- `mipmap-mdpi/` (48x48 pixels)
- `mipmap-hdpi/` (72x72 pixels) 
- `mipmap-xhdpi/` (96x96 pixels)
- `mipmap-xxhdpi/` (144x144 pixels)
- `mipmap-xxxhdpi/` (192x192 pixels)

### 2. How to Resize (Using Online Tools)
1. Go to https://resizeimage.net/ or similar tool
2. Upload `assets/icons/app_icon.png`
3. Resize to each required size:
   - 48x48 → Save as `ic_launcher.png` for mdpi
   - 72x72 → Save as `ic_launcher.png` for hdpi
   - 96x96 → Save as `ic_launcher.png` for xhdpi
   - 144x144 → Save as `ic_launcher.png` for xxhdpi
   - 192x192 → Save as `ic_launcher.png` for xxxhdpi

### 3. Replace Android Icons
Copy the resized icons to these locations:
```
android/app/src/main/res/mipmap-mdpi/ic_launcher.png
android/app/src/main/res/mipmap-hdpi/ic_launcher.png
android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
```

### 4. Update Web Icons (Optional)
Web icons are in `web/icons/`:
- `Icon-192.png` (192x192)
- `Icon-512.png` (512x512)
- `Icon-maskable-192.png` (192x192)
- `Icon-maskable-512.png` (512x512)

### 5. Verify All Platforms
After updating, verify all platforms use the new icon:

**Android:** Check `android/app/src/main/AndroidManifest.xml`
```xml
android:icon="@mipmap/ic_launcher"
```

**iOS:** Already configured in `ios/Runner/Assets.xcassets/AppIcon.appiconset/`

**Web:** Check `web/manifest.json`
```json
"icons": [
  {
    "src": "icons/Icon-192.png",
    "sizes": "192x192",
    "type": "image/png"
  }
]
```

**Windows:** Already configured in `windows/runner/resources/app_icon.ico`

**macOS:** Already configured in `macos/Runner/Assets.xcassets/AppIcon.appiconset/`

## Quick Command to Check Current Icons
```bash
# Check Android icons
dir android\app\src\main\res\mipmap-*\ic_launcher.png

# Check file sizes
dir assets\icons\app_icon.png
```

## Testing the New Icon
1. Clean build: `flutter clean`
2. Rebuild: `flutter build apk` (for Android)
3. Install on device/emulator to see new icon

## Notes
- The icon should be a square PNG with transparent background
- Use circular design with tooth emoji (🦷) and smile (😊)
- Blue gradient background (#4A90E2 to #357ABD)
- Keep it simple and recognizable at small sizes

## Troubleshooting
If the icon doesn't update:
1. Clear app cache on device
2. Uninstall and reinstall the app
3. Run `flutter clean` and rebuild
4. Check Android Studio's "Invalidate Caches and Restart"