import 'dart:ui';
import 'dart:math' as math;

/// Extension methods for the built-in Dart/Flutter Offset class.
extension OffsetExtension on Offset {
  /// Returns a new Offset that is a unit vector (normalized).
  ///
  /// A unit vector has a length (magnitude) of 1.0 and points in the same
  /// direction as the original vector.
  ///
  /// If the current offset is (0, 0), it returns (0, 0) to avoid division by zero.
  Offset normalize() {
    // The magnitude (distance) of the offset
    final double magnitude = distance;

    if (magnitude == 0.0) {
      // Avoid division by zero if the offset is (0, 0)
      return const Offset(0.0, 0.0);
    }

    // Divide both components by the magnitude
    return Offset(dx / magnitude, dy / magnitude);
  }
}
