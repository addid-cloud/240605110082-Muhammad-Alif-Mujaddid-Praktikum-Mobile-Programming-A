import 'package:flutter/material.dart';

import '../services/destination_comments.dart';
import '../services/local_auth.dart';

class DestinationCommentsSection extends StatefulWidget {
  const DestinationCommentsSection({
    super.key,
    required this.destinationId,
    required this.comments,
    required this.user,
    required this.onLogin,
  });
  final String destinationId;
  final DestinationComments comments;
  final LocalUser? user;
  final VoidCallback onLogin;

  @override
  State<DestinationCommentsSection> createState() =>
      _DestinationCommentsSectionState();
}

class _DestinationCommentsSectionState
    extends State<DestinationCommentsSection> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  List<DestinationComment> _comments = [];
  bool _loading = true;
  bool _busy = false;
  String? _loadError;
  String? _actionError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final comments = await widget.comments.load(widget.destinationId);
      if (mounted) setState(() => _comments = comments);
    } catch (_) {
      if (mounted) setState(() => _loadError = 'Komentar belum dapat dimuat.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final user = widget.user;
    if (_busy || user == null || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final updated = await widget.comments.add(
        widget.destinationId,
        user,
        _controller.text,
      );
      if (mounted) {
        setState(() {
          _comments = updated;
          _controller.clear();
        });
      }
    } on CommentException catch (error) {
      if (mounted) setState(() => _actionError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _actionError = 'Komentar gagal disimpan. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(DestinationComment comment) async {
    if (_busy || widget.user == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus komentar?'),
        content: const Text('Komentar ini akan dihapus dari perangkat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _busy = true;
      _actionError = null;
    });
    try {
      final updated = await widget.comments.delete(
        widget.destinationId,
        widget.user!,
        comment.id,
      );
      if (mounted) setState(() => _comments = updated);
    } on CommentException catch (error) {
      if (mounted) setState(() => _actionError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _actionError = 'Komentar gagal dihapus. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _date(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}/${local.month.toString().padLeft(2, '0')}/${local.year} '
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final errorColor = Theme.of(context).colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 40),
        Text(
          'Komentar${_loading || _loadError != null ? '' : ' (${_comments.length})'}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Berbagi cerita dan tips perjalanan.\nKomentar demo hanya terlihat di perangkat ini.',
          style: TextStyle(color: Color(0xFF63766C), fontSize: 12, height: 1.6),
        ),
        const SizedBox(height: 18),
        if (_loading)
          const LinearProgressIndicator()
        else if (_loadError != null) ...[
          Text(_loadError!, style: TextStyle(color: errorColor)),
          TextButton(
            onPressed: _load,
            child: const Text('Muat ulang komentar'),
          ),
        ] else ...[
          if (widget.user == null)
            OutlinedButton.icon(
              onPressed: widget.onLogin,
              icon: const Icon(Icons.login_rounded),
              label: const Text('Masuk untuk berkomentar'),
            )
          else ...[
            Text(
              'Menulis sebagai ${widget.user!.name}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Form(
              key: _formKey,
              child: TextFormField(
                key: const Key('comment-input'),
                controller: _controller,
                enabled: !_busy,
                minLines: 2,
                maxLines: 5,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Tulis komentar',
                  hintText: 'Apa yang menarik dari tempat ini?',
                  alignLabelWithHint: true,
                ),
                validator: (value) => (value?.trim().isEmpty ?? true)
                    ? 'Komentar tidak boleh kosong.'
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: _busy ? null : _send,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, size: 18),
                label: const Text('Kirim komentar'),
              ),
            ),
          ],
          if (_actionError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_actionError!, style: TextStyle(color: errorColor)),
            ),
          const SizedBox(height: 20),
          if (_comments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Belum ada komentar. Jadilah yang pertama berbagi cerita!',
                style: TextStyle(color: Color(0xFF63766C), height: 1.5),
              ),
            )
          else
            for (final comment in _comments)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: Color(0xFFE5EDDE),
                            child: Icon(Icons.person_outline_rounded, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  comment.authorName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _date(comment.createdAt),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF63766C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (comment.authorEmail == widget.user?.email)
                            IconButton(
                              tooltip: 'Hapus komentar',
                              onPressed: _busy ? null : () => _delete(comment),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(comment.text, style: const TextStyle(height: 1.6)),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}
