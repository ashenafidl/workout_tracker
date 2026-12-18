import "package:material_ui/material_ui.dart";

/// A horizontally swipeable set of pages with dot indicators.
///
/// Pass [height] when the parent is unbounded (for example inside a card in a
/// scrolling list). Without it the page view expands to fill its parent.
class SlidePages extends StatefulWidget {
  const new({super.key, required this.pages, this.height});

  final List<Widget> pages;
  final double? height;

  @override
  State<SlidePages> createState() => _SlidePagesState();
}

class _SlidePagesState extends State<SlidePages> {
  late final PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void didUpdateWidget(covariant SlidePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_currentPage >= widget.pages.length) {
      _currentPage = widget.pages.length - 1;
      _controller.jumpToPage(_currentPage);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    if (index == _currentPage) return;
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageView = PageView(
      controller: _controller,
      onPageChanged: (index) {
        if (index == _currentPage) return;
        setState(() => _currentPage = index);
      },
      children: widget.pages,
    );

    return Column(
      mainAxisSize: widget.height == null ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (widget.height case final double height)
          SizedBox(height: height, child: pageView)
        else
          Expanded(child: pageView),
        if (widget.pages.length > 1) ...[
          const SizedBox(height: 4),
          _PageDots(
            count: widget.pages.length,
            activeIndex: _currentPage,
            onTap: _goToPage,
          ),
        ],
      ],
    );
  }
}

class _PageDots extends StatelessWidget {
  const new({
    required this.count,
    required this.activeIndex,
    required this.onTap,
  });

  final int count;
  final int activeIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Semantics(
            button: true,
            selected: i == activeIndex,
            label: "Page ${i + 1} of $count",
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onTap(i),
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: i == activeIndex ? 8 : 6,
                  height: i == activeIndex ? 8 : 6,
                  decoration: BoxDecoration(
                    color: i == activeIndex
                        ? color
                        : color.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
