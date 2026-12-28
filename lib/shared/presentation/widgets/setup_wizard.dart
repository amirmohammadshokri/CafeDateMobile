import 'package:flutter/material.dart';
import '../../../app/theme/app_theme.dart';

class SetupStep {
  const SetupStep({
    required this.title,
    required this.description,
    required this.icon,
    required this.children,
  });
  final String title, description;
  final IconData icon;
  final List<Widget> children;
}

class SetupWizard extends StatefulWidget {
  const SetupWizard({
    super.key,
    required this.steps,
    required this.onSave,
    this.saving = false,
    this.error,
    this.saveLabel = 'ذخیره و پایان',
    this.onStepChanged,
    this.initialStep = 0,
    this.onStepIndexChanged,
    this.draftStatus,
  });
  final int initialStep;
  final ValueChanged<int>? onStepIndexChanged;
  final String? draftStatus;
  final List<SetupStep> steps;
  final Future<void> Function() onSave;
  final bool saving;
  final String? error;
  final String saveLabel;
  final VoidCallback? onStepChanged;
  @override
  State<SetupWizard> createState() => _SetupWizardState();
}

class _SetupWizardState extends State<SetupWizard> {
  late int current;
  @override
  void initState() {
    super.initState();
    current = widget.initialStep.clamp(0, widget.steps.length - 1);
  }

  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void move(int next) {
    FocusScope.of(context).unfocus();
    setState(() => current = next);
    widget.onStepChanged?.call();
    widget.onStepIndexChanged?.call(next);
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final step = widget.steps[current];
    return PopScope(
      canPop: !widget.saving,
      onPopInvokedWithResult: (popped, _) {},
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        step.title,
                        style: const TextStyle(
                          color: CafeColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${current + 1} از ${widget.steps.length}',
                      style: const TextStyle(color: CafeColors.muted),
                    ),
                  ],
                ),
                if (widget.draftStatus != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.cloud_done_outlined,
                          size: 16,
                          color: CafeColors.muted,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.draftStatus!,
                            style: const TextStyle(
                              color: CafeColors.muted,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (current + 1) / widget.steps.length,
                    minHeight: 5,
                    backgroundColor: CafeColors.elevated,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Form(
                  key: form,
                  child: ListView(
                    controller: scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.all(24),
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.all(17),
                          decoration: BoxDecoration(
                            color: CafeColors.accent.withValues(alpha: .13),
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Icon(
                            step.icon,
                            size: 32,
                            color: CafeColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      Text(
                        step.title,
                        style: const TextStyle(
                          fontSize: 28,
                          height: 1.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        step.description,
                        style: const TextStyle(
                          color: CafeColors.muted,
                          height: 1.8,
                        ),
                      ),
                      const SizedBox(height: 26),
                      for (var i = 0; i < step.children.length; i++) ...[
                        step.children[i],
                        const SizedBox(height: 18),
                      ],
                      if (widget.error != null)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            widget.error!,
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: Row(
                children: [
                  if (current > 0) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.saving
                            ? null
                            : () => move(current - 1),
                        child: const Text('قبلی'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: widget.saving
                          ? null
                          : () {
                              if (!form.currentState!.validate()) return;
                              if (current < widget.steps.length - 1) {
                                move(current + 1);
                              } else {
                                widget.onSave();
                              }
                            },
                      child: widget.saving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              current == widget.steps.length - 1
                                  ? widget.saveLabel
                                  : 'ادامه',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SetupChoice extends StatelessWidget {
  const SetupChoice({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? CafeColors.accent.withValues(alpha: .13)
        : CafeColors.surface,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? CafeColors.accent : CafeColors.border,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        color: CafeColors.muted,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: selected ? CafeColors.accent : CafeColors.muted,
            ),
          ],
        ),
      ),
    ),
  );
}
