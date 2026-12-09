import 'package:flutter/material.dart';

import '../models/destination.dart';
import '../models/travel_memory.dart';
import '../models/visit.dart';
import '../services/memories_service.dart';
import '../services/memory_photo_picker.dart';
import '../services/visits_service.dart';

class VisitMissionPage extends StatefulWidget {
  const VisitMissionPage({
    super.key,
    required this.destination,
    required this.service,
    this.takePhoto = takeMemoryPhoto,
  });

  final Destination destination;
  final VisitsService service;
  final Future<MemoryPhoto?> Function() takePhoto;

  @override
  State<VisitMissionPage> createState() => _VisitMissionPageState();
}

class _VisitMissionPageState extends State<VisitMissionPage> {
  VisitMission? _mission;
  int _points = 0;
  bool _busy = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _refresh() async {
    final mission = await widget.service.loadMission(widget.destination.id);
    final points = await widget.service.totalPoints();
    if (!mounted) return;
    setState(() {
      _mission = mission;
      _points = points;
    });
  }

  Future<void> _load() =>
      _run(_refresh, errorMessage: 'Misi belum dapat dimuat. Coba lagi.');

  Future<void> _run(
    Future<void> Function() action, {
    required String errorMessage,
  }) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on VisitException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } on MemoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) setState(() => _error = errorMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _checkIn() async {
    if (_busy) return;
    await _run(() async {
      final added = await widget.service.checkIn(widget.destination.id);
      await _refresh();
      if (added) {
        _showNotice(
          'Check-in berhasil! +${VisitMission.checkInPoints} poin. Misi foto terbuka.',
        );
      }
    }, errorMessage: 'Check-in belum tersimpan. Coba lagi.');
  }

  Future<void> _capture() async {
    if (_busy) return;
    await _run(() async {
      final MemoryPhoto? captured;
      try {
        captured = await widget.takePhoto();
      } on MemoryException {
        rethrow;
      } catch (_) {
        throw const VisitException(
          'Kamera belum dapat dibuka. Periksa izin kamera dan coba lagi.',
        );
      }
      final photo = captured;
      if (photo == null || !mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Simpan foto misi?'),
          content: _MissionPhoto(photo: photo),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Simpan foto'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      final added = await widget.service.completePhotoMission(
        widget.destination.id,
        photo,
      );
      await _refresh();
      if (added) {
        _showNotice('Misi foto selesai! +${VisitMission.photoPoints} poin.');
      }
    }, errorMessage: 'Foto misi belum tersimpan. Coba lagi.');
  }

  @override
  Widget build(BuildContext context) {
    final mission = _mission;
    final theme = Theme.of(context);
    final photo = mission?.photo;
    return PopScope(
      canPop: !_busy || mission == null,
      child: Scaffold(
        appBar: AppBar(title: const Text('Misi wisata')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
              children: [
                Text(
                  widget.destination.name,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 14),
                if (mission == null && _busy) const LinearProgressIndicator(),
                if (mission != null) ...[
                  Card(
                    color: theme.colorScheme.primaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.emoji_events_outlined),
                      title: Text(
                        '$_points poin jelajah',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        photo != null
                            ? '2 dari 2 misi selesai'
                            : mission.checkedIn
                            ? '1 dari 2 misi selesai'
                            : '0 dari 2 misi selesai',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Check-in • +${VisitMission.checkInPoints} poin',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            mission.checkedIn
                                ? 'Check-in selesai.'
                                : 'Konfirmasi saat kamu sudah tiba di destinasi.',
                          ),
                          if (!mission.checkedIn) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _busy ? null : _checkIn,
                              icon: const Icon(Icons.location_on_outlined),
                              label: const Text('Saya sudah tiba'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Foto destinasi • +${VisitMission.photoPoints} poin',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            photo != null
                                ? 'Misi selesai. Fotomu tersimpan di perangkat ini.'
                                : !mission.checkedIn
                                ? 'Check-in untuk membuka misi foto.'
                                : canUseCamera
                                ? 'Ambil satu foto dari kunjunganmu.'
                                : 'Buka misi di ponsel yang mendukung kamera.',
                          ),
                          if (photo != null) ...[
                            const SizedBox(height: 12),
                            _MissionPhoto(photo: photo),
                          ] else if (mission.checkedIn && canUseCamera) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _capture,
                              icon: const Icon(Icons.photo_camera_outlined),
                              label: const Text('Ambil foto misi'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_busy) const LinearProgressIndicator(),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  if (mission == null)
                    TextButton(
                      onPressed: _load,
                      child: const Text('Coba lagi'),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MissionPhoto extends StatelessWidget {
  const _MissionPhoto({required this.photo});

  final MemoryPhoto photo;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Image.memory(
        photo.bytes,
        height: 180,
        fit: BoxFit.cover,
        semanticLabel: 'Foto misi wisata',
        errorBuilder: (_, _, _) => const Text('Foto tidak dapat ditampilkan.'),
      ),
    );
  }
}
