#!/usr/bin/env python3
"""
Simple script to generate app icon description for Smiley Toothy
This script creates instructions for designers to create the app icon
"""

def generate_icon_instructions():
    print("""
    Smiley Toothy App Icon Generation Instructions
    =============================================
    
    App Name: Smiley Toothy
    Package: com.chamuditha.smileytoothy
    
    Icon Requirements:
    -----------------
    1. Design: Tooth emoji (🦷) with smile (😊) inside
    2. Colors:
       - Tooth: White (#FFFFFF)
       - Smile: Yellow (#FFD700)
       - Background: Blue gradient (#4A90E2 to #357ABD)
       - Border: White (#FFFFFF)
    3. Style: Modern, clean, friendly
    4. Shape: Circular
    
    Required Sizes:
    --------------
    Android:
    - mdpi (48x48)
    - hdpi (72x72)
    - xhdpi (96x96)
    - xxhdpi (144x144)
    - xxxhdpi (192x192)
    
    iOS:
    - 20x20 (1x, 2x, 3x)
    - 29x29 (1x, 2x, 3x)
    - 40x40 (1x, 2x, 3x)
    - 60x60 (2x, 3x)
    - 76x76 (1x, 2x)
    - 83.5x83.5 (2x)
    - 1024x1024 (App Store)
    
    Web:
    - 192x192
    - 512x512
    
    Windows:
    - 256x256 (.ico format)
    
    macOS:
    - 16x16, 32x32, 64x64, 128x128, 256x256, 512x512, 1024x1024
    
    Design Guidelines:
    -----------------
    1. Use the tooth emoji (🦷) as base
    2. Add a smiling face (😊) inside the tooth
    3. Use blue gradient background
    4. Keep it simple and recognizable
    5. Ensure it looks good at all sizes
    
    File Naming:
    ------------
    Android: ic_launcher.png (in respective mipmap folders)
    iOS: AppIcon.appiconset (with Contents.json)
    Web: icon-192.png, icon-512.png
    Windows: app_icon.ico
    macOS: app_icon.png (various sizes)
    
    To create the icon:
    1. Use design software (Figma, Adobe Illustrator, etc.)
    2. Create at 1024x1024 size first
    3. Export to all required sizes
    4. Place in appropriate directories
    
    For now, you can use the existing Flutter default icon
    or create a simple one using online tools.
    """)

if __name__ == "__main__":
    generate_icon_instructions()
