# Daily Check-In Strike System

## Overview
A gamified daily check-in system that rewards users for consistent app usage with strike streaks and reward points.

## Features

### 1. Strike Tracking
- **Daily Streaks**: Tracks consecutive days of app usage
- **Automatic Check-In**: Automatically triggers when app opens (once per day)
- **Streak Reset**: Resets if user misses a day
- **Visual Indicator**: 🔥 emoji shows current streak count

### 2. Reward System
- **Daily Reward**: +10 points for daily check-in
- **3-Day Bonus**: +20 points when streak reaches 3 days
- **Weekly Bonus**: +50 points when streak reaches 7 days
- **Cumulative Points**: Total rewards tracked and displayed with ⭐ emoji

### 3. UI Components

#### DailyStrikeWidget
Located at bottom-left of home screen:
- Displays current strike count with 🔥 emoji
- Shows total accumulated reward points with ⭐ emoji
- Animated reward popup when daily check-in completes
- Responsive design that adapts to screen size
- Yellow gradient background with semi-transparent styling

#### Reward Popup Animation
- Scales up with elastic animation when check-in completes
- Shows reward message (e.g., "✨ Daily Check-in! +10 Points")
- Plays success sound effect
- Auto-dismisses after animation

## Implementation Details

### Files Created

1. **lib/service/daily_checkin_service.dart**
   - `getStrikeCount()`: Returns current streak
   - `getLastCheckInDate()`: Returns last check-in date
   - `getTotalRewards()`: Returns accumulated points
   - `hasCheckedInToday()`: Checks if already checked in today
   - `performDailyCheckIn()`: Executes daily check-in logic
   - `getRewardMessage()`: Returns appropriate reward message

2. **lib/screens/home_screen/widgets/daily_strike_widget.dart**
   - Stateful widget with animation controller
   - Displays strike count and reward points
   - Shows animated reward popup on check-in
   - Responsive sizing based on screen width

3. **Updated lib/screens/home_screen/home_screen.dart**
   - Added DailyStrikeWidget import
   - Integrated widget in header row (bottom-left position)
   - Adjusted layout to accommodate strike widget

### Data Persistence
All data stored in Hive settings box:
- `strikeCount`: Current streak number
- `lastCheckInDate`: ISO8601 formatted date string
- `totalRewards`: Cumulative reward points

## User Flow

1. **App Opens**
   - DailyStrikeWidget initializes
   - Checks if user has checked in today
   - If not, performs daily check-in

2. **First Check-In**
   - Strike count set to 1
   - 10 points awarded
   - Reward popup shows "✨ Daily Check-in! +10 Points"
   - Success sound plays

3. **Consecutive Days**
   - Strike count increments
   - Appropriate bonus awarded (3-day or 7-day)
   - Reward popup shows bonus message

4. **Missed Day**
   - Streak resets to 1
   - User starts fresh next day

## Customization

### Modify Reward Amounts
Edit `_getRewardForStreak()` in DailyCheckInService:
```dart
static int _getRewardForStreak(int streak) {
  if (streak % 7 == 0) return 50;  // Change 50 to desired amount
  if (streak % 3 == 0) return 20;  // Change 20 to desired amount
  return 10;                        // Change 10 to desired amount
}
```

### Modify Reward Messages
Edit `getRewardMessage()` in DailyCheckInService:
```dart
static String getRewardMessage(int streak) {
  if (streak % 7 == 0) return '🎉 Weekly Bonus! +50 Points';
  if (streak % 3 == 0) return '🌟 3-Day Streak! +20 Points';
  return '✨ Daily Check-in! +10 Points';
}
```

### Adjust Widget Size
In DailyStrikeWidget, modify the SizedBox width in home_screen.dart:
```dart
SizedBox(
  width: sw * 0.25,  // Change 0.25 to adjust width (0.2 = 20% of screen)
  child: const DailyStrikeWidget(),
),
```

## Testing

### Manual Testing
1. Open app - should show strike count 1 and 10 points
2. Close and reopen same day - should not increment
3. Wait until next day and reopen - should increment to 2
4. Check at day 3 - should show bonus message
5. Check at day 7 - should show weekly bonus message

### Reset for Testing
To reset strike data for testing:
```dart
DailyCheckInService.resetStreak();
```

## Future Enhancements
- Leaderboard for top strikers
- Achievements/badges for milestones
- Redeem points for in-app rewards
- Share streak on social media
- Streak history/calendar view
- Notifications for missed check-ins
