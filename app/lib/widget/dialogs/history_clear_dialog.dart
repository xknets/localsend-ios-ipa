import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:routerino/routerino.dart';

class HistoryClearDialog extends StatefulWidget {
  const HistoryClearDialog({super.key});

  @override
  State<HistoryClearDialog> createState() => _HistoryClearDialogState();
}

class _HistoryClearDialogState extends State<HistoryClearDialog> {
  bool _deleteFiles = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(t.dialogs.historyClearDialog.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.dialogs.historyClearDialog.content),
          const SizedBox(height: 12),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _deleteFiles,
            onChanged: (value) => setState(() => _deleteFiles = value ?? false),
            title: Text(t.dialogs.historyClearDialog.deleteFiles),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => context.pop(),
          child: Text(t.general.cancel),
        ),
        FilledButton(
          onPressed: () => context.pop(_deleteFiles),
          child: Text(t.general.delete),
        ),
      ],
    );
  }
}
