import 'package:flutter/material.dart';

import '../../core/theme/hc_colors.dart';
import '../../core/theme/hc_theme.dart';
import '../../core/theme/hc_typography.dart';
import '../../core/utils/date_format.dart';
import '../../models/planned_visit.dart';
import '../../services/local_database.dart';

enum _SortBy { date, name }

/// Lists the visits saved on this device (SQLite).
///
/// Tap a visit to change its date, swipe it to delete it, pull down to
/// reload, and use the dropdown to change the order. Opened with Navigator.push + MaterialPageRoute.
class PlannedVisitsScreen extends StatefulWidget {
  const PlannedVisitsScreen({super.key});

  @override
  State<PlannedVisitsScreen> createState() => _PlannedVisitsScreenState();
}

class _PlannedVisitsScreenState extends State<PlannedVisitsScreen> {
  final LocalDatabase _db = LocalDatabase.instance;

  List<PlannedVisit> _visits = [];
  bool _loading = true;
  _SortBy _sortBy = _SortBy.date;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final visits = await _db.getVisits();
      if (!mounted) return;
      setState(() {
        _visits = visits;
        _sortVisits();
        _loading = false;
      });
    } catch (e) {
      debugPrint('PlannedVisitsScreen: could not load visits: $e');
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('Could not load your planned visits.');
    }
  }

  void _sortVisits() {
    if (_sortBy == _SortBy.date) {
      _visits.sort((a, b) => a.visitDate.compareTo(b.visitDate));
    } else {
      _visits.sort((a, b) => a.locationName.compareTo(b.locationName));
    }
  }

  void _showMessage(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  Future<void> _delete(PlannedVisit visit) async {
    setState(() => _visits.remove(visit));
    await _db.deleteVisit(visit.id!);
    if (!mounted) return;
    _showMessage(
      'Removed ${visit.locationName}.',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          await _db.saveVisit(visit);
          await _load();
        },
      ),
    );
  }

  /// Edit: pick a new date and update the row.
  Future<void> _changeDate(PlannedVisit visit) async {
    final today = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      helpText: 'Change visit date',
      initialDate: visit.visitDate.isBefore(today) ? today : visit.visitDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    await _db.updateVisit(visit.copyWith(visitDate: picked));
    await _load();
    if (!mounted) return;
    _showMessage('Visit to ${visit.locationName} moved.');
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Clear all visits?'),
            content: const Text('This removes every planned visit.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Clear'),
              ),
            ],
          ),
    );
    if (ok != true) return;

    final removed = List<PlannedVisit>.of(_visits);
    await _db.clearAll();
    setState(() => _visits = []);
    if (!mounted) return;
    _showMessage(
      'All visits cleared.',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          await _db.restoreVisits(removed);
          await _load();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HcColors.night,
      appBar: AppBar(
        title: const Text('Planned Visits'),
        actions: [
          if (_visits.isNotEmpty)
            IconButton(
              tooltip: 'Clear all',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: _clearAll,
            ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        // Always scrollable, so pull-to-refresh also works on an empty list.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(HcSpace.md),
        itemCount: _visits.isEmpty ? 2 : _visits.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return _buildSortRow();
          if (_visits.isEmpty) return _buildEmpty();
          return _buildVisit(_visits[index - 1]);
        },
      ),
    );
  }

  Widget _buildSortRow() {
    return Padding(
      padding: const EdgeInsets.only(bottom: HcSpace.sm),
      child: Row(
        children: [
          Text('Sort by', style: HcText.label),
          const SizedBox(width: HcSpace.sm),
          DropdownButton<_SortBy>(
            value: _sortBy,
            items: const [
              DropdownMenuItem(value: _SortBy.date, child: Text('Date')),
              DropdownMenuItem(value: _SortBy.name, child: Text('Name')),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _sortBy = value;
                _sortVisits();
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.only(top: HcSpace.xxl),
      child: Column(
        children: [
          const Icon(Icons.event_note_outlined, size: 48, color: HcColors.gold),
          const SizedBox(height: HcSpace.md),
          Text('No planned visits yet', style: HcText.headline),
          const SizedBox(height: HcSpace.xs),
          Text(
            'Open a landmark and tap "Plan a Visit".',
            style: HcText.caption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildVisit(PlannedVisit visit) {
    return Dismissible(
      key: ValueKey(visit.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: HcSpace.lg),
        color: HcColors.error,
        child: const Icon(Icons.delete_outline, color: HcColors.plumDeep),
      ),
      onDismissed: (_) => _delete(visit),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.event_available, color: HcColors.gold),
          title: Text(visit.locationName, style: HcText.bodyStrong),
          subtitle: Text(
            HcDateFormat.long(visit.visitDate),
            style: HcText.caption,
          ),
          trailing: const Icon(Icons.edit_calendar, color: HcColors.gold),
          onTap: () => _changeDate(visit),
        ),
      ),
    );
  }
}
