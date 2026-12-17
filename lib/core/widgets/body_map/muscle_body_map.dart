import "package:flutter_svg/flutter_svg.dart";
import "package:material_ui/material_ui.dart";
import "package:workout_tracker/core/widgets/body_map/custom_muscle_overlays.dart";
import "package:workout_tracker/core/widgets/body_map/wger_muscle_overlays.dart";
import "package:workout_tracker/data/models/muscles.dart";

/// Front and back body silhouettes with [colors] painted over each muscle's
/// overlays.
class MuscleBodyMap extends StatelessWidget {
  const new({super.key, required this.colors, this.height = 220});

  final Map<Muscle, Color> colors;
  final double height;

  @override
  Widget build(BuildContext context) {
    final names = colors.keys.map((muscle) => muscle.label).join(", ");
    return Semantics(
      label: names.isEmpty ? "Body map" : "Body map highlighting $names",
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: .center,
            children: [
              for (final view in BodyView.values)
                Flexible(
                  child: _BodyView(view: view, colors: colors),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BodyView extends StatelessWidget {
  const new({required this.view, required this.colors});

  final BodyView view;
  final Map<Muscle, Color> colors;

  // Both source drawings are 200 wide and ~369 tall.
  static const _width = 200.0;
  static const _height = 369.0;

  static const _invert = <double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255, //
    0, 0, -1, 0, 255, //
    0, 0, 0, 1, 0, //
  ];

  String get _asset => switch (view) {
    BodyView.front => "assets/body_map/body_front.svg",
    BodyView.back => "assets/body_map/body_back.svg",
  };

  String? _overlay() {
    final buffer = StringBuffer();
    for (final MapEntry(key: muscle, value: color) in colors.entries) {
      final ids = muscle.overlaysFor(view);
      if (ids.isEmpty) continue;
      final argb = color.toARGB32();
      final hex = (argb & 0xFFFFFF).toRadixString(16).padLeft(6, "0");
      final opacity = ((argb >> 24) / 255).toStringAsFixed(3);
      buffer.write("<g fill-opacity='$opacity'>");
      for (final id in ids) {
        final markup = wgerMuscleOverlays[id] ?? customMuscleOverlays[id]!;
        buffer.write(markup.replaceAll("{fill}", "#$hex"));
      }
      buffer.write("</g>");
    }
    if (buffer.isEmpty) return null;
    return "<svg xmlns='http://www.w3.org/2000/svg' "
        "viewBox='0 0 $_width $_height'>$buffer</svg>";
  }

  @override
  Widget build(BuildContext context) {
    final overlay = _overlay();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AspectRatio(
      aspectRatio: _width / _height,
      child: Stack(
        fit: .expand,
        children: [
          // The drawing is shaded greys (dark outlines on light fills).
          // Inverting it on dark surfaces keeps the muscle definition visible.
          Opacity(
            opacity: 0.45,
            child: SvgPicture.asset(
              _asset,
              colorFilter: isDark ? const ColorFilter.matrix(_invert) : null,
            ),
          ),
          if (overlay != null) SvgPicture.string(overlay),
        ],
      ),
    );
  }
}
