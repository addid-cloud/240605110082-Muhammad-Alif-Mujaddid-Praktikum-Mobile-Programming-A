import 'package:flutter/material.dart';

import '../models/destination.dart';
import '../models/travel_memory.dart';
import '../models/visit.dart';
import '../services/visits_service.dart';

const _reminders = {
  0: 'Saat kunjungan dimulai',
  15: '15 menit sebelumnya',
  60: '1 jam sebelumnya',
  1440: '1 hari sebelumnya',
  -1: 'Tanpa pengingat',
};

String _dateAndTime(DateTime time) =>
    '${memoryDate(time)} • ${_clockTime(TimeOfDay.fromDateTime(time))}';

String _clockTime(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

Future<void> editVisitSchedule(
  BuildContext context, {
  required VisitsService service,
  required Destination destination,
  VisitSchedule? existing,
}) async {
  final visit = await Navigator.of(context).push<VisitSchedule>(
    MaterialPageRoute(
      builder: (_) => _ScheduleEditor(
        service: service,
        destination: destination,
        existing: existing,
      ),
    ),
  );
  if (visit == null || !context.mounted) return;
  final needsInAppReminders =
      visit.reminderMinutes != null && !visit.deviceReminders;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        needsInAppReminders
            ? 'Jadwal disimpan. Pengingat muncul saat aplikasi terbuka.'
            : 'Jadwal kunjungan disimpan.',
      ),
    ),
  );
}

class VisitSchedulesPage extends StatefulWidget {
  const VisitSchedulesPage({
    super.key,
    required this.service,
    required this.onChooseDestination,
    required this.onOpenDestination,
  });

  final VisitsService service;
  final VoidCallback onChooseDestination;
  final ValueChanged<Destination> onOpenDestination;

  @override
  State<VisitSchedulesPage> createState() => _VisitSchedulesPageState();
}

class _VisitSchedulesPageState extends State<VisitSchedulesPage> {
  late var _schedules = widget.service.watchSchedules();
  int? _deleting;

  Future<void> _delete(VisitSchedule visit) async {
    if (_deleting != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus jadwal?'),
        content: Text(
          'Jadwal dan pengingat untuk ${visit.destination.name} akan dihapus.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _deleting = visit.id);
    try {
      await widget.service.deleteSchedule(visit.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jadwal belum bisa dihapus. Coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = null);
    }
  }

  void _chooseDestination() {
    Navigator.pop(context);
    widget.onChooseDestination();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Jadwal wisata')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: StreamBuilder<List<VisitSchedule>>(
            stream: _schedules,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Jadwal belum dapat dimuat.'),
                      TextButton(
                        onPressed: () => setState(
                          () => _schedules = widget.service.watchSchedules(),
                        ),
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                );
              }
              final visits = snapshot.data;
              if (visits == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
                children: [
                  if (visits.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Belum ada jadwal. Pilih destinasi untuk merencanakan kunjungan.',
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: _chooseDestination,
                      icon: const Icon(Icons.add),
                      label: const Text('Pilih destinasi'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final visit in visits)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        leading: const Icon(Icons.event_note_outlined),
                        title: Text(visit.destination.name),
                        subtitle: Text(
                          '${_dateAndTime(visit.startsAt)}\n${_reminderStatus(visit)}',
                        ),
                        onTap: () =>
                            widget.onOpenDestination(visit.destination),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Opsi jadwal ${visit.destination.name}',
                          enabled: _deleting == null,
                          onSelected: (action) {
                            if (action == 'edit') {
                              editVisitSchedule(
                                context,
                                service: widget.service,
                                destination: visit.destination,
                                existing: visit,
                              );
                            } else {
                              _delete(visit);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Ubah jadwal'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus jadwal'),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _reminderStatus(VisitSchedule visit) {
    final now = DateTime.now();
    if (!visit.startsAt.isAfter(now)) return 'Waktu kunjungan telah lewat';
    final pending = visit.alerts.where((alert) => alert.time.isAfter(now));
    if (pending.isEmpty) return _reminders[-1]!;
    final timing = pending.length == 1
        ? _reminders[0]!
        : _reminders[visit.reminderMinutes]!;
    return visit.deviceReminders ? timing : '$timing • Dalam aplikasi';
  }
}

class _ScheduleEditor extends StatefulWidget {
  const _ScheduleEditor({
    required this.service,
    required this.destination,
    this.existing,
  });

  final VisitsService service;
  final Destination destination;
  final VisitSchedule? existing;

  @override
  State<_ScheduleEditor> createState() => _ScheduleEditorState();
}

class _ScheduleEditorState extends State<_ScheduleEditor> {
  late final DateTime _initial = widget.existing?.startsAt ?? _tomorrow();
  late DateTime _date = _initial;
  late TimeOfDay _time = TimeOfDay.fromDateTime(_initial);
  late int _reminder = widget.existing == null
      ? 60
      : widget.existing!.reminderMinutes ?? -1;
  bool _saving = false;
  String? _error;

  DateTime _tomorrow() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 9);
  }

  DateTime get _start =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 5, 12, 31),
      initialDate: _date.isBefore(today) ? today : _date,
      helpText: 'Pilih tanggal kunjungan',
    );
    if (mounted && date != null) setState(() => _date = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Pilih jam kunjungan',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (mounted && time != null) setState(() => _time = time);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final visit = await widget.service.saveSchedule(
        id: widget.existing?.id,
        destination: widget.destination,
        startsAt: _start,
        reminderMinutes: _reminder < 0 ? null : _reminder,
      );
      if (mounted) Navigator.pop(context, visit);
    } on VisitException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Jadwal belum tersimpan. Coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final advanceTimePassed =
        _reminder > 0 &&
        !_start.subtract(Duration(minutes: _reminder)).isAfter(DateTime.now());
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.existing == null ? 'Tambah jadwal' : 'Ubah jadwal',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 30),
              children: [
                Text(
                  widget.destination.name,
                  style: theme.textTheme.headlineSmall,
                ),
                Text(
                  widget.destination.region,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickDate,
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: Text('Tanggal • ${memoryDate(_date)}'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _pickTime,
                  icon: const Icon(Icons.schedule_outlined),
                  label: Text('Jam • ${_clockTime(_time)}'),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  initialValue: _reminder,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pengingat kunjungan',
                    prefixIcon: Icon(Icons.notifications_outlined),
                  ),
                  items: [
                    for (final option in _reminders.entries)
                      DropdownMenuItem(
                        value: option.key,
                        child: Text(option.value),
                      ),
                  ],
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _reminder = value!),
                ),
                if (_reminder >= 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      advanceTimePassed
                          ? 'Waktu pengingat awal sudah lewat. Ajakan misi tetap muncul saat kunjungan dimulai.'
                          : 'Ajakan check-in dan misi foto muncul saat kunjungan dimulai.',
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _saving ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(_saving ? 'Menyimpan…' : 'Simpan jadwal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
