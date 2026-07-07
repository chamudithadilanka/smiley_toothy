# Clean Code Architecture Guide - Smiley Toothy

## Project Structure

```
lib/
├── core/                          # Core layer - reusable components
│   ├── constants/
│   │   └── app_constants.dart    # App-wide constants
│   ├── extensions/
│   │   └── responsive_extension.dart  # Responsive sizing helpers
│   ├── utils/
│   │   └── app_utils.dart        # Common utility functions
│   └── widgets/
│       └── app_card.dart         # Reusable UI components
├── models/                        # Data models
├── screens/                       # UI screens
├── service/                       # Business logic & data access
├── custom_widgets/                # Custom widgets
├── color_theme/                   # Theme configuration
└── main.dart
```

## Clean Code Principles Applied

### 1. **DRY (Don't Repeat Yourself)**
- Extract common UI patterns into reusable widgets
- Use constants instead of magic numbers
- Create utility functions for repeated logic

**Before:**
```dart
Container(
  padding: EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
  ),
  child: child,
)
```

**After:**
```dart
AppCard(child: child)
```

### 2. **SOLID Principles**

#### Single Responsibility
- Each class has one reason to change
- `AppUtils` handles utility functions
- `AppConstants` handles configuration
- `AppCard` handles card UI

#### Open/Closed
- Widgets are open for extension via parameters
- Constants can be easily modified

#### Liskov Substitution
- All widgets follow Flutter's widget contract

#### Interface Segregation
- Small, focused utility classes
- No unnecessary dependencies

#### Dependency Inversion
- Use extensions for common operations
- Inject dependencies where needed

### 3. **Code Organization**

#### Constants
```dart
// Use AppConstants instead of magic numbers
static const int brushReplacementDays = 90;
static const Duration animationDuration = Duration(milliseconds: 300);
```

#### Extensions
```dart
// Use extensions for cleaner code
context.screenWidth
context.responsive(mobile, tablet)
16.0.verticalSpace
```

#### Utilities
```dart
// Centralize common functions
AppUtils.formatDate(date)
AppUtils.dateKey(date)
AppUtils.isToday(date)
```

### 4. **Responsive Design**
```dart
// Use responsive extension
final sw = context.screenWidth;
final sh = context.screenHeight;
final isTablet = context.isTablet;

// Or use helper methods
final width = context.widthPercent(50);  // 50% of screen width
```

### 5. **Naming Conventions**
- Classes: PascalCase (AppCard, HelpSupportScreen)
- Functions/Variables: camelCase (_toggleSidebar, screenWidth)
- Constants: UPPER_SNAKE_CASE or camelCase for static const
- Private members: prefix with underscore (_isSidebarOpen)

### 6. **Code Quality Checklist**

✅ **Do:**
- Use constants for magic numbers
- Extract reusable widgets
- Keep functions small and focused
- Use meaningful variable names
- Add comments for complex logic
- Handle null safety properly
- Use extensions for common operations

❌ **Don't:**
- Hardcode values in widgets
- Repeat code patterns
- Create massive widget trees
- Use single-letter variables
- Ignore null safety warnings
- Create god classes

### 7. **Optimization Tips**

#### Performance
- Use `const` constructors where possible
- Implement `shouldRebuild` in custom painters
- Use `ListView.builder` for long lists
- Avoid rebuilding entire widgets

#### Memory
- Dispose controllers and listeners
- Use `late` for lazy initialization
- Avoid circular references

#### Code Size
- Extract common patterns
- Use composition over inheritance
- Remove unused imports

### 8. **Testing Best Practices**

```dart
// Testable code structure
class BrushService {
  final HiveService hiveService;
  
  BrushService(this.hiveService);  // Dependency injection
  
  int getDaysRemaining() {
    // Pure function - easy to test
    return 90 - _getUsedDays();
  }
}
```

### 9. **Documentation**

```dart
/// Calculates remaining days for brush replacement
/// 
/// Returns the number of days until brush needs replacement.
/// Returns 0 if brush is expired.
int getDaysRemaining() {
  // Implementation
}
```

### 10. **Migration Guide**

To apply these principles to existing code:

1. **Extract Constants**
   - Replace magic numbers with AppConstants
   - Update all screens

2. **Create Reusable Widgets**
   - Identify repeated UI patterns
   - Extract to core/widgets/

3. **Add Extensions**
   - Use responsive extensions in screens
   - Replace manual calculations

4. **Centralize Utilities**
   - Move common functions to AppUtils
   - Update imports

5. **Update Imports**
   ```dart
   import 'package:smiley_toothy/core/constants/app_constants.dart';
   import 'package:smiley_toothy/core/extensions/responsive_extension.dart';
   import 'package:smiley_toothy/core/utils/app_utils.dart';
   import 'package:smiley_toothy/core/widgets/app_card.dart';
   ```

## Benefits

- **Maintainability**: Easy to find and update code
- **Scalability**: Simple to add new features
- **Testability**: Isolated, focused components
- **Readability**: Clear, self-documenting code
- **Reusability**: Common patterns extracted
- **Performance**: Optimized rendering and memory usage

## Resources

- [Flutter Best Practices](https://flutter.dev/docs/testing/best-practices)
- [Dart Style Guide](https://dart.dev/guides/language/effective-dart/style)
- [Clean Code by Robert C. Martin](https://www.oreilly.com/library/view/clean-code-a/9780136083238/)
