/// Experimental Lab-based color detection with selectable color candidates.
///
/// Off by default; enable at build time with:
/// `--dart-define=DRESSEE_LAB_COLOR_DETECTION=true`.
const bool kLabColorDetectionEnabled = bool.fromEnvironment(
  'DRESSEE_LAB_COLOR_DETECTION',
);
