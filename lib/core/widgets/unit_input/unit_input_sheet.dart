import "package:material_ui/material_ui.dart";
import "package:phosphor_icons/phosphor_icons.dart";
import "package:workout_tracker/core/widgets/unit_input/scroll_wheel.dart";
import "package:workout_tracker/core/widgets/unit_input/unit_input_config.dart";
import "package:workout_tracker/core/widgets/unit_input/unit_input_result.dart";
import "package:workout_tracker/data/models/exercises.dart";
import "package:workout_tracker/utils/exercise_label.dart";
import "package:workout_tracker/utils/format_time.dart";

class UnitInputSheet extends StatefulWidget {
  const new({
    super.key,
    required this.title,
    required this.config,
    this.subtitle,
    this.availableTypes,
    this.initialType,
    this.sideCount = 1,
  });

  final String title;
  final String? subtitle;
  final UnitInputConfig config;
  final List<ExerciseType>? availableTypes;
  final ExerciseType? initialType;
  final int sideCount;

  @override
  State<UnitInputSheet> createState() => _UnitInputSheetState();
}

class _UnitInputSheetState extends State<UnitInputSheet> {
  // Current raw values — only one is active depending on config type.
  late int _intValue;
  late double _doubleValue;
  late Duration _duration;
  late UnitInputConfig _config;
  late ExerciseType _selectedType;

  bool _isEditing = false;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _selectedType =
        widget.initialType ??
        switch (widget.config) {
          IntegerInputConfig() => ExerciseType.reps,
          DoubleInputConfig() => ExerciseType.reps,
          DurationInputConfig() => ExerciseType.duration,
        };
    final availableTypes = widget.availableTypes;
    if (availableTypes != null && !availableTypes.contains(_selectedType)) {
      _selectedType = availableTypes.first;
    }
    _config = widget.config;
    if (_configType(_config) != _selectedType) {
      _config = _defaultConfig(_selectedType);
    }
    switch (_config) {
      case final IntegerInputConfig c:
        _intValue = c.initialValue;
      case final DoubleInputConfig c:
        _doubleValue = _roundDecimal(c.initialValue, c.decimalPlaces);
      case final DurationInputConfig c:
        _duration = c.initialDuration;
    }
    _controller = TextEditingController(text: _displayValue());
  }

  ExerciseType _configType(UnitInputConfig config) {
    return switch (config) {
      IntegerInputConfig() => ExerciseType.reps,
      DoubleInputConfig() => ExerciseType.reps,
      DurationInputConfig() => ExerciseType.duration,
    };
  }

  UnitInputConfig _defaultConfig(ExerciseType type) {
    return switch (type) {
      ExerciseType.reps => const IntegerInputConfig(
        initialValue: 10,
        label: "reps",
      ),
      ExerciseType.duration => const DurationInputConfig(
        initialDuration: Duration(seconds: 10),
      ),
    };
  }

  void _selectType(ExerciseType type) {
    setState(() {
      _selectedType = type;
      _config = _defaultConfig(type);
      switch (_config) {
        case final IntegerInputConfig config:
          _intValue = config.initialValue;
        case final DoubleInputConfig config:
          _doubleValue = config.initialValue;
        case final DurationInputConfig config:
          _duration = config.initialDuration;
      }
      _isEditing = false;
      _controller.text = _displayValue();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ─── Display ─────────────────────────────────────────────────────────────

  String _displayValue() {
    return switch (_config) {
      IntegerInputConfig() => "$_intValue",
      final DoubleInputConfig c => _doubleValue.toStringAsFixed(
        c.decimalPlaces,
      ),
      DurationInputConfig() => formatDuration(_duration),
    };
  }

  String _unitLabel() {
    return switch (_config) {
      final IntegerInputConfig c => c.label ?? "",
      final DoubleInputConfig c => c.label ?? "",
      DurationInputConfig() => "",
    };
  }

  String? _perSideLabel() {
    return switch (_config) {
      IntegerInputConfig() => perSideTargetLabel(
        type: ExerciseType.reps,
        sides: widget.sideCount,
        targetReps: _intValue,
      ),
      DurationInputConfig() => perSideTargetLabel(
        type: ExerciseType.duration,
        sides: widget.sideCount,
        targetDurationSeconds: _duration.inSeconds,
      ),
      DoubleInputConfig() => null,
    };
  }

  // ─── Stepper logic ───────────────────────────────────────────────────────
  void _increment() {
    setState(() {
      switch (_config) {
        case final IntegerInputConfig c:
          _intValue += c.step;
        case final DoubleInputConfig c:
          _doubleValue = _roundDecimal(_doubleValue + c.step, c.decimalPlaces);
        case final DurationInputConfig c:
          _duration += Duration(seconds: c.stepSeconds);
      }
    });
  }

  void _decrement() {
    setState(() {
      switch (_config) {
        case final IntegerInputConfig c:
          if (_intValue - c.step >= c.min) _intValue -= c.step;
        case final DoubleInputConfig c:
          final next = _roundDecimal(_doubleValue - c.step, c.decimalPlaces);
          if (next >= c.min) _doubleValue = next;
        case final DurationInputConfig c:
          final next = _duration - Duration(seconds: c.stepSeconds);
          if (next.inSeconds >= 0) _duration = next;
      }
    });
  }

  bool get _canDecrement {
    return switch (_config) {
      final IntegerInputConfig c => _intValue - c.step >= c.min,
      final DoubleInputConfig c =>
        _roundDecimal(_doubleValue - c.step, c.decimalPlaces) >= c.min,
      final DurationInputConfig c =>
        (_duration - Duration(seconds: c.stepSeconds)).inSeconds >= 0,
    };
  }

  // ─── Inline keyboard edit ────────────────────────────────────────────────

  // Duration uses two separate fields (mm:ss) so keyboard edit is disabled for it.
  bool get _supportsKeyboardEdit => _config is! DurationInputConfig;

  bool get _canSubmit {
    return switch (_config) {
      final DoubleInputConfig c =>
        _doubleValue.isFinite && _doubleValue >= c.min,
      _ => true,
    };
  }

  void _startEditing() {
    if (!_supportsKeyboardEdit) return;

    _controller.text = _displayValue();
    _controller.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _controller.text.length,
    );
    setState(() => _isEditing = true);
  }

  bool _commitEdit() {
    var isValid = true;
    switch (_config) {
      case final IntegerInputConfig c:
        final v = int.tryParse(_controller.text);
        if (v != null && v >= c.min) {
          _intValue = v;
        } else {
          isValid = false;
        }
      case final DoubleInputConfig c:
        final value = double.tryParse(_controller.text);
        if (value != null && value.isFinite && value >= c.min) {
          _doubleValue = _roundDecimal(value, c.decimalPlaces);
        } else {
          isValid = false;
        }
      case DurationInputConfig():
        break;
    }
    if (isValid) {
      setState(() {
        _isEditing = false;
        _controller.text = _displayValue();
      });
    }
    return isValid;
  }

  // ─── Result ──────────────────────────────────────────────────────────────

  UnitInputResult _buildResult() {
    return switch (_config) {
      IntegerInputConfig() => IntegerInputResult(
        _intValue,
        type: _selectedType,
      ),
      DoubleInputConfig() => DoubleInputResult(_doubleValue),
      DurationInputConfig() => DurationInputResult(
        _duration,
        type: _selectedType,
      ),
    };
  }

  // ─── Duration picker (mm:ss scroll wheels) ───────────────────────────────

  Widget _buildDurationPicker() {
    final labelStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);

    return Column(
      mainAxisSize: .min,
      children: [
        Row(
          mainAxisAlignment: .center,
          crossAxisAlignment: .center,
          children: [
            ScrollWheel(
              value: _duration.inMinutes,
              max: 99,
              onChanged: (m) {
                setState(() {
                  _duration = Duration(
                    minutes: m,
                    seconds: _duration.inSeconds % 60,
                  );
                });
              },
            ),
            SizedBox(
              width: 24,
              child: Text(
                "⁚",
                style: Theme.of(context).textTheme.displaySmall
                    ?.copyWith(fontWeight: .bold),
                textAlign: .center,
              ),
            ),
            ScrollWheel(
              value: _duration.inSeconds % 60,
              max: 59,
              onChanged: (s) {
                setState(() {
                  _duration = Duration(
                    minutes: _duration.inMinutes,
                    seconds: s,
                  );
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 4),
        // Labels sit below the whole row, aligned to their respective wheels
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: .min,
          children: [
            SizedBox(
              width: 80,
              child: Text("min", textAlign: .center, style: labelStyle),
            ),
            const SizedBox(width: 24),
            SizedBox(
              width: 80,
              child: Text("sec", textAlign: .center, style: labelStyle),
            ),
          ],
        ),
      ],
    );
  }

  // ─── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final isDuration = _config is DurationInputConfig;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + keyboardInset),
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              widget.title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: .center,
            ),
            if (widget.subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.subtitle!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if ((widget.availableTypes?.length ?? 0) > 1) ...[
              const SizedBox(height: 16),
              SegmentedButton<ExerciseType>(
                segments: [
                  for (final type in widget.availableTypes!)
                    ButtonSegment<ExerciseType>(
                      value: type,
                      icon: PhosphorIcon(type.icon),
                      label: Text(type.name),
                    ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (selection) => _selectType(selection.first),
              ),
            ],

            const SizedBox(height: 32),

            if (isDuration)
              _buildDurationPicker()
            else
              Row(
                mainAxisAlignment: .center,
                children: [
                  IconButton(
                    onPressed: _canDecrement ? _decrement : null,
                    icon: const PhosphorIcon(PhosphorIconsDuotone.minus),
                    iconSize: 36,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(64, 64),
                    ),
                  ),
                  GestureDetector(
                    onTap: _startEditing,
                    child: SizedBox(
                      width: 140,
                      child: _isEditing
                          ? TextField(
                              controller: _controller,
                              autofocus: true,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              textAlign: .center,
                              style: Theme.of(context).textTheme.displayLarge
                                  ?.copyWith(fontWeight: .bold),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onSubmitted: (_) {
                                _commitEdit();
                              },
                              onTapOutside: (_) {
                                _commitEdit();
                              },
                            )
                          : Column(
                              mainAxisSize: .min,
                              children: [
                                Text(
                                  _displayValue(),
                                  textAlign: .center,
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayLarge
                                      ?.copyWith(fontWeight: .bold),
                                ),
                                if (_unitLabel().isNotEmpty)
                                  Text(
                                    _unitLabel(),
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant,
                                        ),
                                  ),
                              ],
                            ),
                    ),
                  ),
                  IconButton(
                    onPressed: _increment,
                    icon: const PhosphorIcon(PhosphorIconsDuotone.plus),
                    iconSize: 36,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(64, 64),
                    ),
                  ),
                ],
              ),

            if (_perSideLabel() case final perSide?) ...[
              const SizedBox(height: 12),
              Text(
                perSide,
                textAlign: .center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],

            const SizedBox(height: 32),

            SizedBox(
              height: 48,
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (_isEditing && !_commitEdit()) return;
                  if (_canSubmit) Navigator.pop(context, _buildResult());
                },
                child: Text(_canSubmit ? "Done" : "Enter a valid value"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _roundDecimal(double value, int decimalPlaces) {
    return double.parse(value.toStringAsFixed(decimalPlaces));
  }
}
