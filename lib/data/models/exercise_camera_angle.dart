/// Initial model-viewer orbit used when a built-in animation opens.
class ExerciseCameraAngle {
  const new({required this.theta, required this.phi, this.radius = 100});

  /// Azimuth angle in degrees around the model.
  final double theta;

  /// Polar angle in degrees measured from directly above the model.
  final double phi;

  /// Camera distance as a percentage of the framed model size.
  final double radius;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseCameraAngle &&
          other.theta == theta &&
          other.phi == phi &&
          other.radius == radius;

  @override
  int get hashCode => Object.hash(theta, phi, radius);
}
