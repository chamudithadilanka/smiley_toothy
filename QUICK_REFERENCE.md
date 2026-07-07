# Quick Reference Guide - Clean Code Patterns

## Common Patterns & Solutions

### 1. Responsive Sizing

**❌ Old Way:**
```dart
final size = MediaQuery.of(context).size;
final sw = size.width;
final sh = size.height;
final isTablet = sw > 600;
```

**✅ New Way:**
```dart
final sw = context.screenWidth;
final sh = context.screenHeight;
final isTablet = context.isTablet;
```

---

### 2. Spacing

**❌ Old Way:**
```dart
SizedBox(height: 16.0)
SizedBox(width: 8.0)
```

**✅ New Way:**
```dart
AppConstants.spacingMedium.verticalSpace
AppConstants.spacingSmall.horizontalSpace
```

---

### 3. Cards & Containers

**❌ Old Way:**
```dart
Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: Colors.white.withValues(alpha: 0.1),
    ),
  ),
  child: child,
)
```

**✅ New Way:**
```dart
AppCard(child: child)
```

---

### 4. Info Display

**❌ Old Way:**
```dart
Row(
  children: [
    Icon(Icons.info_rounded, color: Colors.yellow),
    SizedBox(width: 16),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Title', style: TextStyle(...)),
        Text('Subtitle', style: TextStyle(...)),
      ],
    ),
  ],
)
```

**✅ New Way:**
```dart
InfoCard(
  icon: Icons.info_rounded,
  title: 'Title',
  subtitle: 'Subtitle',
)
```

---

### 5. Date Formatting

**❌ Old Way:**
```dart
String _getMonthName(DateTime date) {
  const months = ['January', 'February', ...];
  return months[date.month - 1];
}

String formatted = '${date.day} ${_getMonthName(date)} ${date.year}';
```

**✅ New Way:**
```dart
String formatted = AppUtils.formatDate(date);
```

---

### 6. Date Comparison

**❌ Old Way:**
```dart
bool _isToday(DateTime date) {
  final today = DateTime.now();
  return '${date.year}-${date.month}-${date.day}' ==
         '${today.year}-${today.month}-${today.day}';
}
```

**✅ New Way:**
```dart
bool isToday = AppUtils.isToday(date);
```

---

### 7. Animations

**❌ Old Way:**
```dart
AnimateOnOpen(
  delay: Duration(milliseconds: 150),
  child: child,
)
```

**✅ New Way:**
```dart
AnimateOnOpen(
  delay: AppConstants.delay150,
  child: child,
)
```

---

### 8. Color with Opacity

**❌ Old Way:**
```dart
Colors.white.withValues(alpha: 0.5)
```

**✅ New Way:**
```dart
Colors.white.withOpacity(0.5)
```

---

### 9. Responsive Font Sizes

**❌ Old Way:**
```dart
fontSize: sw * 0.045
fontSize: sw * 0.040
```

**✅ New Way:**
```dart
fontSize: context.responsive(sw * 0.045, 24)
// Or use constants
static const double titleFontMultiplier = 0.045;
```

---

### 10. Conditional Rendering

**❌ Old Way:**
```dart
if (condition) ...[
  Widget1(),
  Widget2(),
]
```

**✅ New Way:**
```dart
if (condition) ...[
  Widget1(),
  Widget2(),
]
// Same, but use spread operator consistently
```

---

## Constants Reference

```dart
// Spacing
AppConstants.spacingXSmall    // 4.0
AppConstants.spacingSmall     // 8.0
AppConstants.spacingMedium    // 16.0
AppConstants.spacingLarge     // 24.0
AppConstants.spacingXLarge    // 32.0

// Border Radius
AppConstants.radiusSmall      // 8.0
AppConstants.radiusMedium     // 12.0
AppConstants.radiusLarge      // 20.0
AppConstants.radiusXLarge     // 40.0

// Animations
AppConstants.animationDuration        // 300ms
AppConstants.shortAnimationDuration   // 150ms
AppConstants.longAnimationDuration    // 500ms

// Delays
AppConstants.delayZero        // 0ms
AppConstants.delay100         // 100ms
AppConstants.delay150         // 150ms
AppConstants.delay200         // 200ms
AppConstants.delay250         // 250ms
AppConstants.delay300         // 300ms
AppConstants.delay350         // 350ms
AppConstants.delay450         // 450ms
AppConstants.delay500         // 500ms
```

---

## Utils Reference

```dart
// Date Formatting
AppUtils.formatDate(date)           // "15 January 2024"
AppUtils.getDayName(date)           // "mon"
AppUtils.getMonthName(date)         // "January"
AppUtils.dateKey(date)              // "2024-01-15"

// Date Comparison
AppUtils.isToday(date)              // true/false
AppUtils.isPast(date)               // true/false
AppUtils.isFuture(date)             // true/false

// UI Helpers
AppUtils.showSnackBar(context, msg) // Show message
AppUtils.debounce(duration, fn)     // Debounce function
```

---

## Extensions Reference

```dart
// Screen Sizing
context.screenWidth                 // Screen width
context.screenHeight                // Screen height
context.statusBarHeight             // Status bar height
context.isTablet                    // Is tablet device

// Responsive Values
context.responsive(mobile, tablet)  // Get responsive value
context.widthPercent(50)            // 50% of screen width
context.heightPercent(50)           // 50% of screen height

// Spacing
16.0.verticalSpace                  // SizedBox(height: 16)
16.0.horizontalSpace                // SizedBox(width: 16)

// Colors
Colors.white.withOpacity(0.5)       // Color with opacity
```

---

## Widget Reference

```dart
// Basic Card
AppCard(child: child)

// Info Card
InfoCard(
  icon: Icons.info_rounded,
  title: 'Title',
  subtitle: 'Subtitle',
)

// Section Title
SectionTitle(title: 'Section')
```

---

## Import Template

```dart
import 'package:flutter/material.dart';
import 'package:smiley_toothy/color_theme/color_theme.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/extensions/responsive_extension.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';
import 'package:smiley_toothy/core/widgets/app_card.dart';
import 'package:smiley_toothy/custom_widgets/animate_on_open.dart';
```

---

## Code Quality Checklist

Before committing code:

- [ ] No hardcoded values (use constants)
- [ ] No repeated code patterns (extract to widgets/utils)
- [ ] Using responsive extensions
- [ ] Using AppUtils for common functions
- [ ] Proper null safety
- [ ] Const constructors where possible
- [ ] Meaningful variable names
- [ ] No unused imports
- [ ] Proper error handling
- [ ] Comments for complex logic

---

## Performance Tips

1. **Use `const` constructors**
   ```dart
   const AppCard(child: child)
   ```

2. **Use `.builder` for lists**
   ```dart
   ListView.builder(itemBuilder: (context, index) => ...)
   ```

3. **Dispose resources**
   ```dart
   @override
   void dispose() {
     controller.dispose();
     super.dispose();
   }
   ```

4. **Avoid rebuilds**
   ```dart
   // Extract to separate widget
   class _MyWidget extends StatelessWidget { ... }
   ```

5. **Use `shouldRebuild` in painters**
   ```dart
   @override
   bool shouldRepaint(CustomPainter oldDelegate) => false;
   ```

---

## Common Mistakes to Avoid

❌ **Don't:**
- Hardcode values: `SizedBox(height: 16)`
- Repeat code: Copy-paste containers
- Use magic numbers: `sw * 0.045`
- Ignore null safety: `value!`
- Create god classes: 500+ line widgets
- Use single-letter variables: `a`, `b`, `x`

✅ **Do:**
- Use constants: `AppConstants.spacingMedium`
- Extract patterns: `AppCard`
- Use multipliers: `AppConstants.titleFontMultiplier`
- Handle nulls: `value ?? defaultValue`
- Split widgets: Multiple small widgets
- Use meaningful names: `screenWidth`, `isExpanded`

---

## Quick Start Template

```dart
import 'package:flutter/material.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/extensions/responsive_extension.dart';
import 'package:smiley_toothy/core/widgets/app_card.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(AppConstants.spacingMedium),
        child: Column(
          children: [
            AppCard(
              child: Text('Hello World'),
            ),
            SizedBox(height: AppConstants.spacingMedium),
            // Add more widgets
          ],
        ),
      ),
    );
  }
}
```

---

**Last Updated:** 2024
**Version:** 1.0
