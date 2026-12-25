import 'package:material_ui/material_ui.dart';
import 'package:lottie/lottie.dart';

class LoadingIndicator extends StatefulWidget {
  const LoadingIndicator({super.key});

  @override
  State<LoadingIndicator> createState() => _LoadingIndicatorState();
}

class _LoadingIndicatorState extends State<LoadingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  int _messageIndex = 0;

  static const List<String> _messages = [
    'Thinking through your question...',
    'Understanding the concept...',
    'Preparing your explanation...',
    'Finding the best way to teach you...',
    'Almost ready...',
  ];

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    _rotateMessage();
  }

  Future<void> _rotateMessage() async {
    while (mounted) {
      await Future<void>.delayed(const Duration(seconds: 3));

      if (!mounted) return;

      setState(() {
        _messageIndex = (_messageIndex + 1) % _messages.length;
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final isDark = theme.brightness == Brightness.dark;

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(
          top: 12,
          bottom: 14,
          left: 4,
        ),
        padding: const EdgeInsets.all(12),
        constraints: const BoxConstraints(maxWidth: 340),
        decoration: BoxDecoration(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.78),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8),
            topRight: Radius.circular(24),
            bottomLeft: Radius.circular(24),
            bottomRight: Radius.circular(24),
          ),
          border: Border.all(
            color: colors.primary.withValues(alpha: 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: colors.primary.withValues(
                alpha: isDark ? 0.14 : 0.07,
              ),
              blurRadius: 24,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated Royal Doll
            SizedBox(
              width: 90,
              height: 90,
              child: Lottie.asset(
                'assets/animations/royal_doll_thinking.json',
                fit: BoxFit.contain,
                repeat: true,
                errorBuilder: (context, error, stackTrace) {
                  return _FallbackAnimation(
                    controller: _pulseController,
                  );
                },
              ),
            ),

            const SizedBox(width: 12),

            // AI status information
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Your AI Study Partner',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),

                  const SizedBox(height: 7),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: Text(
                      _messages[_messageIndex],
                      key: ValueKey(_messageIndex),
                      maxLines: 2,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Animated thinking dots
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (context, child) {
                      return Row(
                        children: List.generate(3, (index) {
                          final phase = (
                            _pulseController.value - index * 0.2
                          ).clamp(0.0, 1.0);

                          return Container(
                            width: 6,
                            height: 6 + phase * 4,
                            margin: const EdgeInsets.only(right: 5),
                            decoration: BoxDecoration(
                              color: colors.primary.withValues(
                                alpha: 0.35 + phase * 0.65,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FallbackAnimation extends StatelessWidget {
  const _FallbackAnimation({
    required this.controller,
  });

  final Animation<double> controller;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Center(
          child: Transform.scale(
            scale: 0.9 + controller.value * 0.1,
            child: Icon(
              Icons.auto_awesome_rounded,
              size: 45,
              color: color.withValues(
                alpha: 0.55 + controller.value * 0.45,
              ),
            ),
          ),
        );
      },
    );
  }
}