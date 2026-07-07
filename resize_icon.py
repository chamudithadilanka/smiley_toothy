#!/usr/bin/env python3
"""
Script to help resize app icon for Smiley Toothy
Note: This script provides instructions, you need to manually resize using image editing software
"""

import os
import sys

def print_instructions():
    print("""
    Smiley Toothy - App Icon Resizing Instructions
    =============================================
    
    Since Python PIL/Pillow might not be installed, here are manual instructions:
    
    1. SOURCE ICON: assets/icons/app_icon.png
    
    2. REQUIRED SIZES for Android:
       - 48x48   → mipmap-mdpi/ic_launcher.png
       - 72x72   → mipmap-hdpi/ic_launcher.png  
       - 96x96   → mipmap-xhdpi/ic_launcher.png
       - 144x144 → mipmap-xxhdpi/ic_launcher.png
       - 192x192 → mipmap-xxxhdpi/ic_launcher.png
    
    3. HOW TO RESIZE MANUALLY:
       
       Option A: Online Tools
       1. Go to https://resizeimage.net/
       2. Upload app_icon.png
       3. Set dimensions to each required size
       4. Download and save to appropriate folder
       
       Option B: Image Editing Software
       1. Open app_icon.png in Photoshop/GIMP/Paint.NET
       2. Resize to each size
       3. Save as PNG with same name
    
    4. FOLDER STRUCTURE:
       android/app/src/main/res/
       ├── mipmap-mdpi/
       │   └── ic_launcher.png (48x48)
       ├── mipmap-hdpi/
       │   └── ic_launcher.png (72x72)
       ├── mipmap-xhdpi/
       │   └── ic_launcher.png (96x96)
       ├── mipmap-xxhdpi/
       │   └── ic_launcher.png (144x144)
       └── mipmap-xxxhdpi/
           └── ic_launcher.png (192x192)
    
    5. VERIFICATION:
       After copying files, run:
       dir android\\app\\src\\main\\res\\mipmap-*\\ic_launcher.png
    
    6. CLEAN AND REBUILD:
       flutter clean
       flutter build apk
    """)

def check_current_files():
    print("\nChecking current Android icon files...")
    
    android_dirs = [
        "mipmap-mdpi",
        "mipmap-hdpi", 
        "mipmap-xhdpi",
        "mipmap-xxhdpi",
        "mipmap-xxxhdpi"
    ]
    
    base_path = "android/app/src/main/res"
    
    for dir_name in android_dirs:
        file_path = os.path.join(base_path, dir_name, "ic_launcher.png")
        if os.path.exists(file_path):
            size = os.path.getsize(file_path)
            print(f"✓ {dir_name}/ic_launcher.png exists ({size} bytes)")
        else:
            print(f"✗ {dir_name}/ic_launcher.png missing")
    
    # Check source icon
    source_icon = "assets/icons/app_icon.png"
    if os.path.exists(source_icon):
        size = os.path.getsize(source_icon)
        print(f"\n✓ Source icon: {source_icon} exists ({size} bytes)")
    else:
        print(f"\n✗ Source icon: {source_icon} not found!")

if __name__ == "__main__":
    print_instructions()
    check_current_files()