import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/unloud_theme.dart';

class _MotivationSlide {
  const _MotivationSlide(this.tag, this.headline, this.sub);
  final String tag;
  final String headline;
  final String sub;
}

const _slides = <_MotivationSlide>[
  _MotivationSlide(
    'SCROLL LESS',
    'Put the feed down. Pick up your goals.',
    'Every 20 minutes saved from scrolling compounds into real progress.',
  ),
  _MotivationSlide(
    'MEANINGFUL TIME',
    'Trade mindless taps for real memories.',
    'Invest your evening in family, hobbies, or building something proud.',
  ),
  _MotivationSlide(
    'DEEP FOCUS',
    'One focused hour beats five distracted ones.',
    'Protect your attention like your most valuable asset.',
  ),
  _MotivationSlide(
    'DISCIPLINE',
    'Consistency creates the future you want.',
    'Show up daily — even when motivation takes a break.',
  ),
  _MotivationSlide(
    'FITNESS',
    'Strong body. Clear mind.',
    'Swap 45 minutes of phone time for a workout that powers your day.',
  ),
  _MotivationSlide(
    'STUDY & SKILLS',
    'Learn something today your future self will thank you for.',
    'Read 10 pages, finish a chapter, or practice a high-value skill.',
  ),
  _MotivationSlide(
    'OWN YOUR TIME',
    'Two hours saved daily = 730 hours a year.',
    'That is a full month of life reclaimed for what matters most.',
  ),
  _MotivationSlide(
    'DIGITAL HEALTH',
    'A calmer mind starts with fewer notifications.',
    'Build healthier digital habits and sleep better tonight.',
  ),
];

/// Automatically rotating motivational carousel shown on the Home screen.
class MotivationalCarousel extends StatefulWidget {
  const MotivationalCarousel({
    super.key,
    this.autoRotate = true,
    this.interval = const Duration(seconds: 5),
  });

  final bool autoRotate;
  final Duration interval;

  @override
  State<MotivationalCarousel> createState() => _MotivationalCarouselState();
}

class _MotivationalCarouselState extends State<MotivationalCarousel> {
  final _controller = PageController();
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (widget.autoRotate) {
      _timer = Timer.periodic(widget.interval, (_) {
        if (!mounted || !_controller.hasClients) return;
        final next = (_index + 1) % _slides.length;
        _controller.animateToPage(
          next,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 156,
          child: PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (i) {
              if (mounted) setState(() => _index = i);
            },
            itemBuilder: (_, i) {
              final s = _slides[i];
              return Container(
                margin: const EdgeInsets.only(right: 4),
                padding: const EdgeInsets.all(USpace.lg),
                decoration: BoxDecoration(
                  color: UColors.calm.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(URadius.card),
                  border: Border.all(
                    color: UColors.calm.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.tag,
                      style: UText.mono12Caps.copyWith(color: UColors.calm),
                    ),
                    const SizedBox(height: USpace.xs),
                    Text(
                      s.headline,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: UText.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: UColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: UText.small.copyWith(color: UColors.muted),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: USpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _index ? 16 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == _index ? UColors.calm : UColors.hairline,
                  borderRadius: BorderRadius.circular(URadius.pill),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
