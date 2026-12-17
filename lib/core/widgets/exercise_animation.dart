import "package:flutter_3d_controller/flutter_3d_controller.dart";
import "package:material_ui/material_ui.dart";

class ExerciseAnimation extends StatefulWidget {
  const new({super.key, required this.animationName});

  final String animationName;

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
    if (oldWidget.animationName != widget.animationName &&
        _controller.onModelLoaded.value) {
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
      src: "assets/models/body.glb",
      progressBarColor: Colors.transparent,
    );
  }
}
