// Android MediaRecorder reports the peak since the previous sample.
// A short burst alone must not submit. Allow natural pauses between numbers.
enum SpeechEnd { quiet, complete, expired }

class SpeechPause {
  int voiced = 0, lastVoice = 0;
  double floor = 160;
  SpeechEnd? sample(int ms, int level) {
    if (level > (floor * 2.8).clamp(460, 3500)) {
      voiced++;
      lastVoice = ms;
    } else if (voiced < 2) {
      floor = .8 * floor + .2 * level;
    }
    if (voiced >= 2 && ms - lastVoice >= 1450) return SpeechEnd.complete;
    if (voiced < 2 && ms >= 7500) return SpeechEnd.quiet;
    if (ms >= 24000) return SpeechEnd.expired;
    return null;
  }
}
