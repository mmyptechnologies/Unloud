import 'package:material_ui/material_ui.dart';

import '../theme/unloud_theme.dart';

/// Standard screen frame: 48/24/28 padding, [top] content at the top,
/// [bottom] pinned to the bottom when there is room, and scrolling when
/// there is not (small phones, large text).
class UScreen extends StatelessWidget {
  const UScreen({
    super.key,
    required this.top,
    this.middle = const [],
    this.bottom = const [],
    this.padding = const EdgeInsets.fromLTRB(
      USpace.screenX,
      USpace.screenTop,
      USpace.screenX,
      USpace.screenBottom,
    ),
    this.bottomGap = USpace.md,
  });

  final List<Widget> top;

  /// Optional block centred between [top] and [bottom] (focus ring).
  final List<Widget> middle;
  final List<Widget> bottom;
  final EdgeInsets padding;
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return SafeArea(
      top: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: padding.copyWith(
              top: padding.top + (topInset > 24 ? topInset - 24 : 0),
            ),
            sliver: SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...top,
                  if (middle.isNotEmpty) ...[
                    const Spacer(),
                    const SizedBox(height: USpace.xxl),
                    ...middle,
                  ],
                  if (bottom.isNotEmpty) ...[
                    const Spacer(),
                    const SizedBox(height: USpace.xxl),
                    for (var i = 0; i < bottom.length; i++) ...[
                      if (i > 0) SizedBox(height: bottomGap),
                      bottom[i],
                    ],
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Screen title row with an optional trailing action (44 px tall).
class TitleRow extends StatelessWidget {
  const TitleRow({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: USpace.minTouch),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: UText.headline.copyWith(
                  color: UPalette.of(context).fg,
                  height: 1.2,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
