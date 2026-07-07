import 'package:flutter/material.dart';
import 'package:smiley_toothy/core/constants/app_constants.dart';
import 'package:smiley_toothy/core/utils/app_utils.dart';

class SoundTestWidget extends StatelessWidget {
  const SoundTestWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sound Test'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Test All Sounds',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            _SoundButton(
              label: '🎉 Happy Sound',
              soundPath: AppConstants.soundHappy,
              color: Colors.green,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '😢 Sad Sound',
              soundPath: AppConstants.soundSad,
              color: Colors.blue,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '😤 Crash Sound',
              soundPath: AppConstants.soundCrash,
              color: Colors.red,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '😊 Lovely Sound',
              soundPath: AppConstants.soundLovely,
              color: Colors.orange,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '✅ Success Sound',
              soundPath: AppConstants.soundSuccess,
              color: Colors.purple,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '🎯 Completed Sound',
              soundPath: AppConstants.soundCompleted,
              color: Colors.teal,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '⏰ Missed Sound',
              soundPath: AppConstants.soundMissed,
              color: Colors.amber,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '❌ Error Sound',
              soundPath: AppConstants.soundError,
              color: Colors.pink,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '🔔 Notification Sound',
              soundPath: AppConstants.soundNotification,
              color: Colors.indigo,
            ),
            const SizedBox(height: 10),
            _SoundButton(
              label: '👆 Click Sound',
              soundPath: AppConstants.soundClick,
              color: Colors.cyan,
            ),
            const SizedBox(height: 30),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Instructions:',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '1. Make sure device volume is ON\n'
                    '2. Ensure sound files exist in assets/sounds/\n'
                    '3. Tap each button to test the sound\n'
                    '4. Check console for debug messages\n'
                    '5. If no sound, check file paths in AppConstants',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundButton extends StatefulWidget {
  final String label;
  final String soundPath;
  final Color color;

  const _SoundButton({
    required this.label,
    required this.soundPath,
    required this.color,
  });

  @override
  State<_SoundButton> createState() => _SoundButtonState();
}

class _SoundButtonState extends State<_SoundButton> {
  bool _isPlaying = false;

  void _playSound() async {
    setState(() => _isPlaying = true);
    print('Testing sound: ${widget.soundPath}');
    await AppUtils.playSound(widget.soundPath);
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      setState(() => _isPlaying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: _isPlaying ? null : _playSound,
      style: ElevatedButton.styleFrom(
        backgroundColor: widget.color,
        disabledBackgroundColor: widget.color.withValues(alpha: 0.5),
        padding: const EdgeInsets.symmetric(vertical: 16),
      ),
      child: Text(
        _isPlaying ? 'Playing...' : widget.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
