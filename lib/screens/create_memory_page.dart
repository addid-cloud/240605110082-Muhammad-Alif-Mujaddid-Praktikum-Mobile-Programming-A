import 'package:flutter/material.dart';

import '../models/destination.dart';
import '../models/travel_memory.dart';
import '../services/local_auth.dart';
import '../services/memories_service.dart';
import '../services/memory_photo_picker.dart';

class CreateMemoryPage extends StatefulWidget {
  const CreateMemoryPage({
    super.key,
    required this.user,
    required this.service,
    this.destination,
    this.suggestions = const [],
    this.photoPicker = pickMemoryPhotos,
  });
  final LocalUser user;
  final MemoriesService service;
  final Destination? destination;
  final List<Destination> suggestions;
  final MemoryPhotoPicker photoPicker;

  @override
  State<CreateMemoryPage> createState() => _CreateMemoryPageState();
}

class _CreateMemoryPageState extends State<CreateMemoryPage> {
  final _form = GlobalKey<FormState>();
  late final _destination = TextEditingController(
    text: widget.destination?.name,
  );
  late final _region = TextEditingController(text: widget.destination?.region);
  final _caption = TextEditingController();
  late String? _destinationId = widget.destination?.id;
  DateTime _visitedAt = DateTime.now();
  final _photos = <MemoryPhoto>[];
  bool _picking = false;
  bool _publishing = false;
  String? _error;
  bool get _busy => _picking || _publishing;

  @override
  void dispose() {
    _destination.dispose();
    _region.dispose();
    _caption.dispose();
    super.dispose();
  }

  Future<void> _pick({bool camera = false}) async {
    if (_busy || _photos.length >= MemoriesService.maxPhotos) return;
    setState(() {
      _picking = true;
      _error = null;
    });
    try {
      final List<MemoryPhoto> selected;
      if (camera) {
        final photo = await takeMemoryPhoto();
        selected = [?photo];
      } else {
        selected = await widget.photoPicker(
          MemoriesService.maxPhotos - _photos.length,
        );
      }
      for (final photo in selected) {
        MemoriesService.validatePhoto(photo);
      }
      if (_photos.length + selected.length > MemoriesService.maxPhotos) {
        throw const MemoryException(
          'Satu kenangan dapat berisi maksimal 4 foto.',
        );
      }
      if (mounted) setState(() => _photos.addAll(selected));
    } on MemoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = camera
              ? 'Kamera belum dapat dibuka. Periksa izin kamera dan coba lagi.'
              : 'Galeri belum dapat dibuka. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _publish() async {
    if (_busy || !_form.currentState!.validate()) return;
    if (_photos.isEmpty) {
      setState(() => _error = 'Tambahkan setidaknya satu foto kenangan.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      await widget.service.publish(
        user: widget.user,
        photos: _photos,
        destinationId: _destinationId,
        destinationName: _destination.text,
        region: _region.text,
        caption: _caption.text,
        visitedAt: _visitedAt,
      );
      if (mounted) {
        setState(() => _publishing = false);
        Navigator.of(context).pop(true);
      }
    } on MemoryException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Kenangan belum tersimpan. Pastikan penyimpanan perangkat masih tersedia, lalu coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Kenangan baru')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
                children: [
                  const Text(
                    'Pernah di sini.\nSelalu di hati.',
                    style: TextStyle(
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Simpan foto dan cerita kecil dari perjalananmu.',
                    style: TextStyle(color: Color(0xFF63766C), height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  if (_photos.isEmpty)
                    Material(
                      color: const Color(0xFFE5EDDE),
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _busy ? null : _pick,
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 48,
                                color: Color(0xFF123D32),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _picking
                                    ? 'Membuka pemilih foto…'
                                    : 'Pilih foto kenangan',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                '1–4 foto • JPG, PNG, WebP • Maks. 2 MB/foto',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF63766C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_photos.isNotEmpty) ...[
                    SizedBox(
                      height: 172,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _photos.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(width: 12),
                        itemBuilder: (context, index) => SizedBox(
                          width: 148,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: Image.memory(
                                  _photos[index].bytes,
                                  fit: BoxFit.cover,
                                  cacheWidth: 400,
                                  semanticLabel: 'Foto kenangan ${index + 1}',
                                  errorBuilder: (_, error, stack) =>
                                      const Center(
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                        ),
                                      ),
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: IconButton.filled(
                                  tooltip: 'Hapus foto ${index + 1}',
                                  style: IconButton.styleFrom(
                                    backgroundColor: Colors.black54,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () => setState(
                                          () => _photos.removeAt(index),
                                        ),
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (_photos.length < MemoriesService.maxPhotos)
                      TextButton.icon(
                        onPressed: _busy ? null : _pick,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: Text(
                          _picking
                              ? 'Membuka pemilih foto…'
                              : 'Tambah foto (${_photos.length}/4)',
                        ),
                      ),
                  ],
                  if (canUseCamera &&
                      _photos.length < MemoriesService.maxPhotos)
                    TextButton.icon(
                      onPressed: _busy ? null : () => _pick(camera: true),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Ambil foto dengan kamera'),
                    ),
                  const SizedBox(height: 24),
                  TextFormField(
                    key: const Key('memory-destination'),
                    controller: _destination,
                    enabled: !_busy,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Destinasi yang dikunjungi',
                      prefixIcon: Icon(Icons.place_outlined),
                    ),
                    onChanged: (_) => _destinationId = null,
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? 'Tulis nama destinasi.'
                        : null,
                  ),
                  if (widget.destination == null &&
                      widget.suggestions.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: widget.suggestions
                          .take(4)
                          .map(
                            (destination) => ActionChip(
                              label: Text(destination.name),
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                      _destination.text = destination.name;
                                      _region.text = destination.region;
                                      _destinationId = destination.id;
                                    }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _region,
                    enabled: !_busy,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Daerah / provinsi (opsional)',
                      prefixIcon: Icon(Icons.map_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _busy
                        ? null
                        : () async {
                            final now = DateTime.now();
                            final selected = await showDatePicker(
                              context: context,
                              initialDate: _visitedAt,
                              firstDate: DateTime(1900),
                              lastDate: DateTime(now.year, now.month, now.day),
                              helpText: 'Tanggal kunjungan',
                            );
                            if (selected != null && mounted) {
                              setState(() => _visitedAt = selected);
                            }
                          },
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: Text('Dikunjungi ${memoryDate(_visitedAt)}'),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const Key('memory-caption'),
                    controller: _caption,
                    enabled: !_busy,
                    minLines: 3,
                    maxLines: 7,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Cerita perjalanan (opsional)',
                      hintText: 'Momen apa yang paling ingin kamu ingat?',
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _busy ? null : _publish,
                    icon: _publishing
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_outlined),
                    label: Text(_publishing ? 'Menyimpan…' : 'Bagikan ke feed'),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Mode demo • Kenangan dapat dilihat akun lain di perangkat ini. Foto tidak dikirim ke server.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF63766C),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
