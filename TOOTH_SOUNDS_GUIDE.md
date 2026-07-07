# Tooth Image Container Sounds Guide

## Overview
Sound effects have been integrated into all tooth image containers on the home screen. Each container plays a unique sound when tapped, providing audio feedback for different tooth states and actions.

## Sound Mapping

### 1. Main Tooth Image (Center - Breathing Tooth) 🦷
**Location:** `lib/screens/home_screen/widgets/breething_tooth.dart`

Plays different sounds based on the tooth's emotional state:

| Tooth State | Sound | File | Trigger |
|---|---|---|---|
| **Happy** 🎉 | Happy sound | `happy.mp3` | Both morning & night brushing completed |
| **Sad** 😢 | Sad sound | `sad.mp3` | One brushing session missed |
| **Crash** 😤 | Crash/Alert sound | `crash.mp3` | Both brushing sessions missed |
| **Normal** 😊 | Lovely sound | `lovely.mp3` | Ready to brush / No sessions completed yet |

**How it works:**
- User taps the main tooth image in the center
- Emoji spray animation plays
- Sound plays based on current tooth mood
- Emojis burst out from the tooth

**Code:**
```dart
void _playSoundForStatus(_ToothStatus status) {
  switch (status) {
    case _ToothStatus.happy:
      AppUtils.playSound(AppConstants.soundHappy);
      break;
    case _ToothStatus.sad:
      AppUtils.playSound(AppConstants.soundSad);
      break;
    case _ToothStatus.crash:
      AppUtils.playSound(AppConstants.soundCrash);
      break;
    case _ToothStatus.normal:
      AppUtils.playSound(AppConstants.soundLovely);
      break;
  }
}
```

---

### 2. Left Container - Smile Teeth with Brush 😊
**Location:** `lib/screens/home_screen/widgets/home_screen_container_box_left.dart`

**Sound:** Lovely sound (`lovely.mp3`)
**Trigger:** Tap on the smile teeth with brush image
**Purpose:** Encourages user to check upcoming brushing schedule

**Code:**
```dart
GestureDetector(
  onTap: () => AppUtils.playSound(AppConstants.soundLovely),
  child: Image.asset(
    "assets/image/smile_teeth_with_brush.png",
    width: sw * 0.17,
    height: sh * 0.060,
    fit: BoxFit.contain,
  ),
)
```

---

### 3. Right Container - Brush Image 🪥
**Location:** `lib/screens/home_screen/widgets/home_screen_container_box.dart`

**Sound:** Success sound (`success.mp3`)
**Trigger:** Tap on the brush image
**Purpose:** Positive feedback for brush replacement tracking

**Code:**
```dart
GestureDetector(
  onTap: () => AppUtils.playSound(AppConstants.soundSuccess),
  child: Image.asset(
    "assets/image/brush.png",
    width: sw * 0.18,
    height: sh * 0.06,
    fit: BoxFit.contain,
    color: _isExpired ? Colors.redAccent.withValues(alpha: 0.7) : null,
  ),
)
```

---

## Sound Files Required

Create `assets/sounds/` folder and add these audio files:

```
assets/sounds/
├── happy.mp3          (Celebratory sound - 0.5-1.5s)
├── sad.mp3            (Gentle sad sound - 0.5-1.5s)
├── crash.mp3          (Alert/warning sound - 0.5-1.5s)
├── lovely.mp3         (Cheerful/positive sound - 0.5-1.5s)
├── success.mp3        (Success/achievement sound - 0.5-1.5s)
├── completed.mp3      (Completion sound - 0.5-1.5s)
├── missed.mp3         (Alert sound - 0.5-1.5s)
├── error.mp3          (Error sound - 0.5-1.5s)
├── click.mp3          (Click/tap sound - 0.2-0.5s)
└── notification.mp3   (Notification sound - 0.5-1.5s)
```

---

## Sound Constants

All sounds are defined in `lib/core/constants/app_constants.dart`:

```dart
// Sound Assets
static const String soundSuccess = 'assets/sounds/success.mp3';
static const String soundError = 'assets/sounds/error.mp3';
static const String soundClick = 'assets/sounds/click.mp3';
static const String soundNotification = 'assets/sounds/notification.mp3';
static const String soundCompleted = 'assets/sounds/completed.mp3';
static const String soundMissed = 'assets/sounds/missed.mp3';
static const String soundHappy = 'assets/sounds/happy.mp3';
static const String soundSad = 'assets/sounds/sad.mp3';
static const String soundCrash = 'assets/sounds/crash.mp3';
static const String soundLovely = 'assets/sounds/lovely.mp3';
```

---

## User Experience Flow

### Scenario 1: User Completes Both Sessions
1. Tooth state changes to **Happy** 🎉
2. User taps main tooth image
3. **Happy sound** plays
4. Celebratory emojis burst out (❤️, ✨, 🎉)

### Scenario 2: User Misses One Session
1. Tooth state changes to **Sad** 😢
2. User taps main tooth image
3. **Sad sound** plays
4. Sad emojis burst out (😢, 💧, 🥺)

### Scenario 3: User Misses Both Sessions
1. Tooth state changes to **Crash** 😤
2. User taps main tooth image
3. **Crash/Alert sound** plays
4. Alert emojis burst out (😬, 💥, ⚡)

### Scenario 4: Normal State (Ready to Brush)
1. Tooth state is **Normal** 😊
2. User taps main tooth image
3. **Lovely sound** plays
4. Positive emojis burst out (😊, ✨, 🦷)

### Scenario 5: Check Schedule
1. User taps left container (smile teeth image)
2. **Lovely sound** plays
3. Encourages checking upcoming brushing times

### Scenario 6: Check Brush Status
1. User taps right container (brush image)
2. **Success sound** plays
3. Positive reinforcement for brush tracking

---

## Implementation Details

### Files Modified:
1. **breething_tooth.dart**
   - Added `_playSoundForStatus()` method
   - Plays sound on tap based on tooth mood
   - Integrated with emoji spray animation

2. **home_screen_container_box_left.dart**
   - Wrapped tooth image in `GestureDetector`
   - Plays lovely sound on tap

3. **home_screen_container_box.dart**
   - Wrapped brush image in `GestureDetector`
   - Plays success sound on tap

4. **app_constants.dart**
   - Added 4 new sound constants (happy, sad, crash, lovely)

---

## Audio Recommendations

### Happy Sound 🎉
- Upbeat, celebratory tone
- Bright, positive melody
- Duration: 1-1.5 seconds
- Example: Chime, bell, or victory fanfare

### Sad Sound 😢
- Gentle, melancholic tone
- Soft, sympathetic melody
- Duration: 0.8-1.2 seconds
- Example: Soft piano, gentle strings

### Crash Sound 😤
- Alert, warning tone
- Attention-grabbing but not harsh
- Duration: 0.5-1 second
- Example: Alert beep, warning tone

### Lovely Sound 😊
- Cheerful, friendly tone
- Warm, inviting melody
- Duration: 0.8-1.2 seconds
- Example: Sparkle, twinkle, or cheerful chime

### Success Sound ✅
- Positive, achievement tone
- Satisfying, rewarding sound
- Duration: 0.5-1 second
- Example: Success chime, achievement bell

---

## Testing

### Test Each Sound:
1. **Happy:** Complete both morning and night brushing, tap tooth
2. **Sad:** Complete only one session, tap tooth
3. **Crash:** Don't complete any sessions, tap tooth
4. **Lovely:** Normal state, tap tooth or left container
5. **Success:** Tap right container (brush image)

### Verify:
- Sound plays immediately on tap
- No lag or delay
- Volume is appropriate
- Sound doesn't interrupt other audio
- Sound plays on both Android and iOS

---

## Future Enhancements

- Add sound toggle in settings
- Add volume control slider
- Add different sound themes
- Add haptic feedback alongside sounds
- Add sound for other interactions (button clicks, notifications)
- Add sound for schedule completion/missed events
