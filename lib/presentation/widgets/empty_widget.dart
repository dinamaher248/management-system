import 'package:flutter/material.dart';

class EmptyWidget extends StatelessWidget {
  final String message;
  final VoidCallback? action;
  final String? actionLabel;
  const EmptyWidget(this.message, {super.key, this.action, this.actionLabel});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox,
            size: 64,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(message),
          if (action != null) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: action,
              child: Text(actionLabel ?? 'Create'),
            ),
          ],
        ],
      ),
    );
  }
}
