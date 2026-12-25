import 'package:flutter/material.dart';

import '../../../core/config/app_fonts.dart';
import '../../../core/storage/peer_note_store.dart';
import '../../../l10n/app_localizations.dart';
import '../../widgets/sheet_helpers.dart';

Future<String?> showPeerNoteSheet(
  BuildContext context, {
  required String initialNote,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
    shape: kSheetShape,
    builder: (_) => PeerNoteSheet(initialNote: initialNote),
  );
}

class PeerNoteSheet extends StatefulWidget {
  final String initialNote;

  const PeerNoteSheet({super.key, required this.initialNote});

  @override
  State<PeerNoteSheet> createState() => _PeerNoteSheetState();
}

class _PeerNoteSheetState extends State<PeerNoteSheet> {
  late final _controller = TextEditingController(text: widget.initialNote);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.peerNoteTitle,
              style: TextStyle(
                color: cs.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w600,
                fontFamily: displayFontOf(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.peerNotePrivacyHint,
              style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 8,
              maxLength: PeerNoteStore.maxLength,
              textCapitalization: TextCapitalization.sentences,
              style: TextStyle(color: cs.onSurface),
              decoration: InputDecoration(
                hintText: l10n.peerNoteHint,
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_controller.text),
              child: Text(l10n.scheduledSave),
            ),
            if (widget.initialNote.isNotEmpty)
              TextButton(
                onPressed: () => Navigator.of(context).pop(''),
                child: Text(
                  l10n.peerNoteDelete,
                  style: TextStyle(color: cs.error),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
