import "package:flutter_3d_controller/flutter_3d_controller.dart";
import "package:material_ui/material_ui.dart";
import "package:workout_tracker/data/models/exercise_camera_angle.dart";

const defaultExerciseAnimationName = "body";

class ExerciseAnimation extends StatefulWidget {
  const new({
    super.key,
    required this.animationName,
    required this.animationFile,
    this.initialCamera,
  });

  final String animationName;

  /// Filename under `assets/models/`.
  final String animationFile;

  /// Camera orbit applied once the model finishes loading.
  final ExerciseCameraAngle? initialCamera;

  @override
  State<ExerciseAnimation> createState() => _ExerciseAnimationState();
}

class _ExerciseAnimationState extends State<ExerciseAnimation> {
  final Flutter3DController _controller = Flutter3DController();

  @override
  void initState() {
    super.initState();
    _controller.onModelLoaded.addListener(_onModelLoaded);
  }

  void _onModelLoaded() {
    if (_controller.onModelLoaded.value) {
      _applyInitialCamera();
      _controller.playAnimation(animationName: widget.animationName);
    }
  }

  void _applyInitialCamera() {
    final camera = widget.initialCamera;
    if (camera == null) {
      _controller.resetCameraOrbit();
      return;
    }
    _controller.setCameraOrbit(camera.theta, camera.phi, camera.radius);
  }

  @override
  void didUpdateWidget(covariant ExerciseAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    final animationChanged =
        oldWidget.animationName != widget.animationName ||
        oldWidget.animationFile != widget.animationFile;
    final cameraChanged = oldWidget.initialCamera != widget.initialCamera;
    if (_controller.onModelLoaded.value) {
      if (cameraChanged) _applyInitialCamera();
      if (animationChanged) {
        _controller.playAnimation(animationName: widget.animationName);
      }
    }
  }

  @override
  void dispose() {
    _controller.onModelLoaded.removeListener(_onModelLoaded);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Flutter3DViewer(
      controller: _controller,
      src: "assets/models/${widget.animationFile}",
      progressBarColor: Colors.transparent,
    );
  }
}
