import "package:flutter_3d_controller/flutter_3d_controller.dart";
import "package:material_ui/material_ui.dart";
import "package:workout_tracker/data/models/built_in_exercises.dart";

const defaultExerciseAnimationName = "body";

class ExerciseAnimation extends StatefulWidget {
  const new({
    super.key,
    required this.animationName,
    this.animationFile = defaultExerciseAnimationFile,
  });

  final String animationName;

  /// Filename under `assets/models/`.
  final String animationFile;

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
      _controller.playAnimation(animationName: widget.animationName);
    }
  }

  @override
  void didUpdateWidget(covariant ExerciseAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    final animationChanged =
        oldWidget.animationName != widget.animationName ||
        oldWidget.animationFile != widget.animationFile;
    if (animationChanged && _controller.onModelLoaded.value) {
      _controller.playAnimation(animationName: widget.animationName);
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
