import 'package:flutter/material.dart';

import '../models/travel_memory.dart';
import '../services/local_auth.dart';
import '../services/memories_service.dart';
import 'memory_photo_gallery.dart';

class MemoriesFeedTab extends StatefulWidget {
  const MemoriesFeedTab({
    super.key,
    required this.service,
    required this.user,
    required this.onCreate,
    required this.onLogin,
  });
  final MemoriesService service;
  final LocalUser? user;
  final VoidCallback onCreate;
  final VoidCallback onLogin;

  @override
  State<MemoriesFeedTab> createState() => _MemoriesFeedTabState();
}

class _MemoriesFeedTabState extends State<MemoriesFeedTab> {
  List<TravelMemory> _memories = [];
  bool _loading = true;
  bool _mine = false;
  bool _hasMore = false;
  int _limit = 10;
  int _request = 0;
  String? _error;
  final _busy = <String>{};

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_changed);
    _load();
  }

  @override
  void dispose() {
    widget.service.removeListener(_changed);
    super.dispose();
  }

  void _changed() => _load();

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await widget.service.load(
        authorEmail: _mine ? widget.user?.email : null,
        limit: _limit + 1,
      );
      if (!mounted || request != _request) return;
      setState(() {
        _hasMore = posts.length > _limit;
        _memories = posts.take(_limit).toList();
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Feed belum dapat dimuat. Silakan coba lagi.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _action(TravelMemory memory, {bool delete = false}) async {
    final user = widget.user;
    if (user == null) {
      widget.onLogin();
      return;
    }
    if (_busy.contains(memory.id)) return;
    if (delete) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Hapus kenangan?'),
          content: const Text(
            'Foto dan cerita ini akan dihapus dari feed perangkat ini.',
          ),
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
    }
    setState(() => _busy.add(memory.id));
    try {
      if (delete) {
        await widget.service.delete(memory.id, user);
      } else {
        await widget.service.toggleLike(memory.id, user);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is MemoryException
                  ? error.message
                  : 'Perubahan belum tersimpan. Silakan coba lagi.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy.remove(memory.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Jejak perjalanan',
                            style: TextStyle(
                              fontSize: 28,
                              letterSpacing: -0.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton.filled(
                          tooltip: 'Bagikan kenangan',
                          onPressed: widget.user == null
                              ? widget.onLogin
                              : widget.onCreate,
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFF123D32),
                          ),
                          icon: const Icon(Icons.add_photo_alternate_outlined),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tempat boleh jauh. Kenangannya tetap dekat.',
                      style: TextStyle(
                        color: Color(0xFF63766C),
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ChoiceChip(
                          label: const Text('Semua cerita'),
                          selected: !_mine,
                          onSelected: (_) {
                            setState(() {
                              _mine = false;
                              _limit = 10;
                              _memories = [];
                            });
                            _load();
                          },
                        ),
                        ChoiceChip(
                          label: const Text('Kenangan saya'),
                          selected: _mine,
                          onSelected: (_) {
                            if (widget.user == null) {
                              widget.onLogin();
                              return;
                            }
                            setState(() {
                              _mine = true;
                              _limit = 10;
                              _memories = [];
                            });
                            _load();
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Feed demo • Terlihat pada perangkat ini',
                      style: TextStyle(color: Color(0xFF63766C), fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (_loading && _memories.isNotEmpty)
                const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: _loading && _memories.isEmpty
                      ? const Center(child: CircularProgressIndicator())
                      : ListView.builder(
                          key: PageStorageKey('memories-feed-$_mine'),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
                          itemCount: _memories.isEmpty || _error != null
                              ? 1
                              : _memories.length + 1,
                          itemBuilder: (context, index) {
                            if (_error != null) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 40,
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.cloud_off_outlined,
                                      size: 42,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(_error!, textAlign: TextAlign.center),
                                    TextButton(
                                      onPressed: _load,
                                      child: const Text('Coba lagi'),
                                    ),
                                  ],
                                ),
                              );
                            }
                            if (_memories.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 38,
                                ),
                                child: Column(
                                  children: [
                                    const CircleAvatar(
                                      radius: 40,
                                      backgroundColor: Color(0xFFE5EDDE),
                                      child: Icon(
                                        Icons.photo_library_outlined,
                                        size: 36,
                                        color: Color(0xFF123D32),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    Text(
                                      _mine
                                          ? 'Belum ada kenanganmu'
                                          : 'Cerita pertamamu menanti',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    const Text(
                                      'Pernah ke tempat yang berkesan?\nSimpan fotonya dan ceritakan momennya di sini.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Color(0xFF63766C),
                                        height: 1.6,
                                      ),
                                    ),
                                    const SizedBox(height: 22),
                                    FilledButton.icon(
                                      onPressed: widget.user == null
                                          ? widget.onLogin
                                          : widget.onCreate,
                                      icon: Icon(
                                        widget.user == null
                                            ? Icons.login_rounded
                                            : Icons
                                                  .add_photo_alternate_outlined,
                                      ),
                                      label: Text(
                                        widget.user == null
                                            ? 'Masuk untuk berbagi'
                                            : 'Buat kenangan pertama',
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            if (index == _memories.length) {
                              return _hasMore
                                  ? TextButton(
                                      onPressed: _loading
                                          ? null
                                          : () {
                                              _limit += 10;
                                              _load();
                                            },
                                      child: const Text('Muat lebih banyak'),
                                    )
                                  : const Padding(
                                      padding: EdgeInsets.symmetric(
                                        vertical: 16,
                                      ),
                                      child: Text(
                                        'Setiap perjalanan punya cerita.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF63766C),
                                        ),
                                      ),
                                    );
                            }
                            final memory = _memories[index];
                            return _MemoryCard(
                              key: ValueKey(memory.id),
                              memory: memory,
                              isOwn: memory.authorEmail == widget.user?.email,
                              isLiked: memory.likedBy.contains(
                                widget.user?.email,
                              ),
                              busy: _busy.contains(memory.id),
                              onLike: () => _action(memory),
                              onDelete: () => _action(memory, delete: true),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemoryCard extends StatelessWidget {
  const _MemoryCard({
    super.key,
    required this.memory,
    required this.isOwn,
    required this.isLiked,
    required this.busy,
    required this.onLike,
    required this.onDelete,
  });
  final TravelMemory memory;
  final bool isOwn;
  final bool isLiked;
  final bool busy;
  final VoidCallback onLike;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 22),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: Color(0xFFE5EDDE),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: Color(0xFF123D32),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memory.authorName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      memoryDate(memory.createdAt.toLocal()),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF63766C),
                      ),
                    ),
                  ],
                ),
              ),
              if (isOwn)
                IconButton(
                  tooltip: 'Hapus kenangan',
                  onPressed: busy ? null : onDelete,
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
            ],
          ),
        ),
        MemoryPhotoGallery(
          key: PageStorageKey(memory.id),
          photos: memory.photos,
          destinationName: memory.destinationName,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: isLiked ? 'Batal suka' : 'Sukai kenangan',
                    onPressed: busy ? null : onLike,
                    icon: Icon(
                      isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isLiked
                          ? const Color(0xFFBA5E4A)
                          : const Color(0xFF123D32),
                    ),
                  ),
                  Text(
                    '${memory.likedBy.length} suka',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.check_circle_outline_rounded,
                    size: 15,
                    color: Color(0xFF47745C),
                  ),
                  const SizedBox(width: 5),
                  const Text(
                    'Sudah dikunjungi',
                    style: TextStyle(fontSize: 11, color: Color(0xFF47745C)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                memory.destinationName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                [
                  if (memory.region.isNotEmpty) memory.region,
                  memoryDate(memory.visitedAt),
                ].join(' • '),
                style: const TextStyle(fontSize: 12, color: Color(0xFF63766C)),
              ),
              if (memory.caption.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(memory.caption, style: const TextStyle(height: 1.6)),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
