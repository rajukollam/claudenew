import 'package:flutter/material.dart';

class AttachmentButton extends StatefulWidget {
  const AttachmentButton({super.key, required this.icon, required this.label, required this.color, required this.onPressed});
  final IconData icon;
  final String label;
  final Color color;
  final Future<void> Function() onPressed;
  @override
  State<AttachmentButton> createState() => _AttachmentButtonState();
}

class _AttachmentButtonState extends State<AttachmentButton> {
  bool _hovered = false;
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() { _hovered = false; _pressed = false; }),
    child: GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 150), curve: Curves.easeOutCubic,
        scale: _pressed ? .94 : (_hovered ? 1.04 : 1),
        child: InkWell(
          onTap: widget.onPressed, borderRadius: BorderRadius.circular(20),
          splashColor: widget.color.withValues(alpha: .22),
          child: SizedBox(width: 92, child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(duration: const Duration(milliseconds: 180), width: 68, height: 68,
                decoration: BoxDecoration(color: widget.color.withValues(alpha: _hovered ? .28 : .20), shape: BoxShape.circle, border: Border.all(color: widget.color.withValues(alpha: .28))),
                child: Icon(widget.icon, color: widget.color, size: 32)),
              const SizedBox(height: 10),
              Text(widget.label, style: Theme.of(context).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
            ]),
          )),
        ),
      ),
    ),
  );
}
