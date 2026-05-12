import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../core/theme/app_theme.dart';
import '../models/hour_request.dart';
import '../models/opportunity.dart';
import '../models/nonprofit_org.dart';
import '../providers/hour_request_provider.dart';
import '../providers/opportunity_provider.dart';
import '../providers/nonprofit_provider.dart';
import '../providers/user_provider.dart';
import '../services/nonprofit_service.dart';
import '../widgets/vc_card.dart';
import '../widgets/vc_empty_state.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HourRequestProvider>();
    final adminName = context.select<UserProvider, String>((u) => u.name);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded,
                  size: 18, color: Colors.white),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Admin Panel',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                Text('Signed in as $adminName',
                    style: const TextStyle(fontSize: 10, color: Colors.white54)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, size: 20),
            tooltip: 'Sign Out',
            onPressed: () => context.read<UserProvider>().signOut(),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          indicatorColor: AppTheme.rose,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          isScrollable: true,
          labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          tabs: [
            Tab(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Pending'),
                if (provider.pendingCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.rose,
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Text('${provider.pendingCount}',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                ],
              ]),
            ),
            const Tab(text: 'History'),
            const Tab(text: 'Add Event'),
            const Tab(text: 'Add NGO'),
          ],
        ),
      ),
      body: Column(
        children: [
          _StatsBar(provider: provider),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _PendingList(provider: provider),
                _HistoryList(provider: provider),
                const _AddEventTab(),
                const _AddNgoTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Stats bar ─────────────────────────────────────────────────────────────────
class _StatsBar extends StatelessWidget {
  final HourRequestProvider provider;
  const _StatsBar({required this.provider});

  @override
  Widget build(BuildContext context) {
    final approved = provider.all.where((r) => r.status == HourRequestStatus.approved).length;
    final rejected = provider.all.where((r) => r.status == HourRequestStatus.rejected).length;

    return Container(
      color: AppTheme.primaryDark,
      padding: const EdgeInsets.fromLTRB(AppTheme.md, 0, AppTheme.md, AppTheme.md),
      child: Row(children: [
        _StatTile(Icons.hourglass_top_rounded, '${provider.pendingCount}', 'Pending', AppTheme.warning),
        _StatTile(Icons.check_circle_outline, '$approved', 'Approved', AppTheme.success),
        _StatTile(Icons.cancel_outlined, '$rejected', 'Rejected', AppTheme.error),
        _StatTile(Icons.list_alt_rounded, '${provider.all.length}', 'Total', AppTheme.primaryLight),
      ]),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _StatTile(this.icon, this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Column(children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(color: color, fontSize: 17, fontWeight: FontWeight.w900)),
          Text(label,
              style: AppTheme.labelSmall.copyWith(color: Colors.white60, fontSize: 9)),
        ]),
      ),
    );
  }
}

// ── Pending list ──────────────────────────────────────────────────────────────
class _PendingList extends StatelessWidget {
  final HourRequestProvider provider;
  const _PendingList({required this.provider});

  @override
  Widget build(BuildContext context) {
    final requests = provider.pending;
    if (requests.isEmpty) {
      return const VCEmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: 'All clear!',
        subtitle: 'No pending hour requests right now.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.md),
      itemCount: requests.length,
      itemBuilder: (_, i) => _RequestCard(request: requests[i]),
    );
  }
}

// ── History list ──────────────────────────────────────────────────────────────
class _HistoryList extends StatelessWidget {
  final HourRequestProvider provider;
  const _HistoryList({required this.provider});

  @override
  Widget build(BuildContext context) {
    final history = provider.all.where((r) => r.status != HourRequestStatus.pending).toList();
    if (history.isEmpty) {
      return const VCEmptyState(
        icon: Icons.history_rounded,
        title: 'No history yet',
        subtitle: 'Approved and rejected requests will appear here.',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppTheme.md),
      itemCount: history.length,
      itemBuilder: (_, i) => _HistoryTile(request: history[i]),
    );
  }
}

// ── Add Event tab ─────────────────────────────────────────────────────────────
class _AddEventTab extends StatefulWidget {
  const _AddEventTab();

  @override
  State<_AddEventTab> createState() => _AddEventTabState();
}

class _AddEventTabState extends State<_AddEventTab> {
  final _titleCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _spotsCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();

  String _category = 'Food & Hunger';
  String _difficulty = 'Beginner';
  bool _featured = false;
  DateTime _date = DateTime.now().add(const Duration(days: 7));
  bool _saving = false;
  String? _error;

  static const _categories = [
    'Food & Hunger', 'Environment', 'Education', 'Elderly Care',
    'Animal Welfare', 'Health & Wellness', 'Arts & Culture',
    'Community Support', 'Emergency Aid',
  ];
  static const _difficulties = ['Beginner', 'Intermediate', 'Advanced'];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _orgCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _spotsCtrl.dispose();
    _hoursCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    final org = _orgCtrl.text.trim();
    final desc = _descCtrl.text.trim();
    final loc = _locationCtrl.text.trim();
    final spots = int.tryParse(_spotsCtrl.text.trim());
    final hours = double.tryParse(_hoursCtrl.text.trim());
    final email = _emailCtrl.text.trim();

    if (title.isEmpty || org.isEmpty || desc.isEmpty || loc.isEmpty ||
        spots == null || spots <= 0 || hours == null || hours <= 0 || email.isEmpty) {
      setState(() => _error = 'Please fill in all required fields with valid values.');
      return;
    }

    setState(() { _saving = true; _error = null; });

    final opp = Opportunity(
      id: 'admin_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      organization: org,
      description: desc,
      date: _date,
      location: loc,
      totalSpots: spots,
      category: _category,
      imageEmoji: '',
      hoursCommitment: hours,
      contactEmail: email,
      featured: _featured,
      difficulty: _difficulty,
    );

    context.read<OpportunityProvider>().addOpportunity(opp);

    // Clear form
    _titleCtrl.clear(); _orgCtrl.clear(); _descCtrl.clear();
    _locationCtrl.clear(); _spotsCtrl.clear(); _hoursCtrl.clear();
    _emailCtrl.clear();
    setState(() { _saving = false; _featured = false; _date = DateTime.now().add(const Duration(days: 7)); });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Event added successfully!'), backgroundColor: AppTheme.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.event_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: AppTheme.sm),
            Text('Add New Volunteer Event', style: AppTheme.titleLarge),
          ]),
          const SizedBox(height: AppTheme.md),
          if (_error != null)
            Container(
              padding: const EdgeInsets.all(AppTheme.sm),
              margin: const EdgeInsets.only(bottom: AppTheme.md),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.error_outline, color: AppTheme.error, size: 16),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: AppTheme.bodyMedium.copyWith(color: AppTheme.error))),
              ]),
            ),
          VCCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Event Details', style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
                const SizedBox(height: AppTheme.md),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Event Title *',
                    prefixIcon: Icon(Icons.title_rounded),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                TextField(
                  controller: _orgCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Organization Name *',
                    prefixIcon: Icon(Icons.business_rounded),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    prefixIcon: Icon(Icons.description_outlined),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                TextField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Location *',
                    prefixIcon: Icon(Icons.location_on_outlined),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Contact Email *',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.md),
          VCCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Configuration', style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
                const SizedBox(height: AppTheme.md),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _spotsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total Spots *',
                        prefixIcon: Icon(Icons.people_outline),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: TextField(
                      controller: _hoursCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Hours *',
                        prefixIcon: Icon(Icons.access_time_rounded),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: AppTheme.sm),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: AppTheme.sm),
                DropdownButtonFormField<String>(
                  initialValue: _difficulty,
                  decoration: const InputDecoration(
                    labelText: 'Difficulty',
                    prefixIcon: Icon(Icons.bar_chart_rounded),
                  ),
                  items: _difficulties.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                  onChanged: (v) => setState(() => _difficulty = v!),
                ),
                const SizedBox(height: AppTheme.sm),
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Event Date',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    child: Text(DateFormat('EEE, MMM d, yyyy').format(_date)),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Featured Event', style: AppTheme.titleMedium),
                  subtitle: Text('Show this event in the Featured section',
                      style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                  value: _featured,
                  activeThumbColor: AppTheme.primary,
                  onChanged: (v) => setState(() => _featured = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTheme.lg),
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: AppTheme.coloredShadow(AppTheme.primary),
            ),
            child: ElevatedButton.icon(
              icon: _saving
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.add_circle_outline, size: 20),
              label: const Text('Add Event'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              onPressed: _saving ? null : _submit,
            ),
          ),
          const SizedBox(height: AppTheme.md),
          _EventsAddedList(),
        ],
      ),
    );
  }
}

class _EventsAddedList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final opps = context.watch<OpportunityProvider>().opportunities
        .where((o) => o.id.startsWith('admin_'))
        .toList();
    if (opps.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recently Added Events', style: AppTheme.titleLarge),
        const SizedBox(height: AppTheme.sm),
        ...opps.map((o) => Padding(
          padding: const EdgeInsets.only(bottom: AppTheme.sm),
          child: VCCard(
            child: Row(children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: AppTheme.categoryGrad(o.category)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.event_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: AppTheme.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(o.title, style: AppTheme.titleMedium, overflow: TextOverflow.ellipsis),
                  Text('${o.organization} · ${o.category}',
                      style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                ]),
              ),
              if (o.featured)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppTheme.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  ),
                  child: Text('Featured', style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.accentDark, fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
        )),
      ],
    );
  }
}

// ── Add NGO tab ───────────────────────────────────────────────────────────────
class _AddNgoTab extends StatefulWidget {
  const _AddNgoTab();

  @override
  State<_AddNgoTab> createState() => _AddNgoTabState();
}

class _AddNgoTabState extends State<_AddNgoTab> {
  // Manual entry controllers
  final _nameCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  String _nteeCode = 'B';
  String? _manualError;

  // API search state
  final _searchCtrl = TextEditingController();
  final _service = NonprofitService();
  List<NonprofitOrg> _searchResults = [];
  bool _searching = false;
  String? _searchError;
  final Set<int> _importedEins = {}; // track already-imported EINs this session

  static const _nteeOptions = [
    ('A', 'Arts & Culture'),
    ('B', 'Education'),
    ('C', 'Environment'),
    ('D', 'Animals'),
    ('E', 'Health'),
    ('I', 'Human Services'),
    ('Q', 'International'),
    ('R', 'Public Benefit'),
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    _websiteCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  // ── Live API search ──────────────────────────────────────────────────────────
  Future<void> _runSearch() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    setState(() { _searching = true; _searchError = null; _searchResults = []; });
    try {
      final results = await _service.search(q, limit: 10);
      setState(() { _searchResults = results; _searching = false; });
      if (results.isEmpty) setState(() => _searchError = 'No results found for "$q". Try a different keyword.');
    } catch (e) {
      setState(() { _searching = false; _searchError = 'Search failed. Check your internet connection.'; });
    }
  }

  void _importOrg(NonprofitOrg org) {
    context.read<NonprofitProvider>().addOrg(org);
    setState(() => _importedEins.add(org.ein));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${org.name} imported!'),
        backgroundColor: AppTheme.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── Manual entry ─────────────────────────────────────────────────────────────
  void _submitManual() {
    final name = _nameCtrl.text.trim();
    final city = _cityCtrl.text.trim();
    final state = _stateCtrl.text.trim();

    if (name.isEmpty || city.isEmpty || state.isEmpty) {
      setState(() => _manualError = 'Name, city, and state are required.');
      return;
    }

    setState(() => _manualError = null);

    final org = NonprofitOrg(
      ein: DateTime.now().millisecondsSinceEpoch % 999999999,
      name: name,
      city: city,
      state: state.toUpperCase(),
      nteeCode: _nteeCode,
      website: _websiteCtrl.text.trim().isEmpty ? null : _websiteCtrl.text.trim(),
    );

    context.read<NonprofitProvider>().addOrg(org);
    _nameCtrl.clear(); _cityCtrl.clear(); _stateCtrl.clear(); _websiteCtrl.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('NGO added successfully!'), backgroundColor: AppTheme.success),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localOrgs = context.watch<NonprofitProvider>().localOrgs;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ──────────────────────────────────────────────────────────
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: AppTheme.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.domain_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: AppTheme.sm),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Add NGO', style: AppTheme.titleLarge),
              Text('Search live or add manually', style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
            ]),
          ]),

          const SizedBox(height: AppTheme.md),

          // ── Live API Search section ─────────────────────────────────────────
          VCCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.travel_explore_rounded, size: 16, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Text('Search ProPublica Nonprofit Directory',
                      style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
                ]),
                const SizedBox(height: 4),
                Text('Search 1.8M+ registered US 501(c)(3) charities',
                    style: AppTheme.bodyMedium.copyWith(fontSize: 11, color: AppTheme.textHint)),
                const SizedBox(height: AppTheme.md),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onSubmitted: (_) => _runSearch(),
                      decoration: InputDecoration(
                        hintText: 'e.g. "food bank", "habitat", "literacy"',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 16),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() { _searchResults = []; _searchError = null; });
                                },
                              )
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Container(
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                      ),
                      onPressed: _searching ? null : _runSearch,
                      child: _searching
                          ? const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : const Text('Search', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),

                // Search status
                if (_searchError != null) ...[
                  const SizedBox(height: AppTheme.sm),
                  Container(
                    padding: const EdgeInsets.all(AppTheme.sm),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: AppTheme.warning.withValues(alpha: 0.25)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.info_outline, size: 14, color: AppTheme.warning),
                      const SizedBox(width: 6),
                      Expanded(child: Text(_searchError!, style: AppTheme.bodyMedium.copyWith(fontSize: 12))),
                    ]),
                  ),
                ],

                // Search results
                if (_searchResults.isNotEmpty) ...[
                  const SizedBox(height: AppTheme.md),
                  Row(children: [
                    Container(width: 3, height: 14,
                        decoration: BoxDecoration(gradient: AppTheme.primaryGradient,
                            borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 6),
                    Text('${_searchResults.length} results', style: AppTheme.titleMedium),
                    const Spacer(),
                    Text('Tap Import to add to your app', style: AppTheme.labelSmall),
                  ]),
                  const SizedBox(height: AppTheme.sm),
                  ..._searchResults.map((org) {
                    final alreadyImported = _importedEins.contains(org.ein) ||
                        localOrgs.any((l) => l.ein == org.ein);
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppTheme.sm),
                      padding: const EdgeInsets.all(AppTheme.sm),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(
                          color: alreadyImported
                              ? AppTheme.success.withValues(alpha: 0.3)
                              : AppTheme.divider,
                        ),
                      ),
                      child: Row(children: [
                        Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: org.categoryColors),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.domain_rounded, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: AppTheme.sm),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(org.name,
                                style: AppTheme.titleMedium.copyWith(fontSize: 13),
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            Text('${org.location} · ${org.categoryLabel}',
                                style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                            if (org.ein > 0)
                              Text('EIN: ${_formatEin(org.ein)}',
                                  style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
                          ]),
                        ),
                        const SizedBox(width: AppTheme.sm),
                        alreadyImported
                            ? Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.success.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                                  border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  const Icon(Icons.check_rounded, size: 12, color: AppTheme.success),
                                  const SizedBox(width: 3),
                                  Text('Added', style: AppTheme.labelSmall.copyWith(
                                      color: AppTheme.success, fontWeight: FontWeight.w700)),
                                ]),
                              )
                            : GestureDetector(
                                onTap: () => _importOrg(org),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: AppTheme.primaryGradient,
                                    borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                                  ),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    const Icon(Icons.download_rounded, size: 12, color: Colors.white),
                                    const SizedBox(width: 3),
                                    const Text('Import', style: TextStyle(
                                        color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ]),
                                ),
                              ),
                      ]),
                    );
                  }),
                ],
              ],
            ),
          ),

          const SizedBox(height: AppTheme.md),

          // ── Manual entry section ────────────────────────────────────────────
          VCCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.edit_rounded, size: 16, color: AppTheme.primary),
                  const SizedBox(width: 6),
                  Text('Add Manually', style: AppTheme.titleMedium.copyWith(color: AppTheme.primary)),
                ]),
                const SizedBox(height: AppTheme.md),
                if (_manualError != null)
                  Container(
                    padding: const EdgeInsets.all(AppTheme.sm),
                    margin: const EdgeInsets.only(bottom: AppTheme.md),
                    decoration: BoxDecoration(
                      color: AppTheme.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline, color: AppTheme.error, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_manualError!, style: AppTheme.bodyMedium.copyWith(color: AppTheme.error))),
                    ]),
                  ),
                TextField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Organization Name *',
                    prefixIcon: Icon(Icons.business_rounded),
                  ),
                ),
                const SizedBox(height: AppTheme.sm),
                Row(children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _cityCtrl,
                      decoration: const InputDecoration(
                        labelText: 'City *',
                        prefixIcon: Icon(Icons.location_city_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  Expanded(
                    child: TextField(
                      controller: _stateCtrl,
                      maxLength: 2,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'State *',
                        counterText: '',
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: AppTheme.sm),
                DropdownButtonFormField<String>(
                  initialValue: _nteeCode,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: _nteeOptions
                      .map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2)))
                      .toList(),
                  onChanged: (v) => setState(() => _nteeCode = v!),
                ),
                const SizedBox(height: AppTheme.sm),
                TextField(
                  controller: _websiteCtrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Website (optional)',
                    prefixIcon: Icon(Icons.language_rounded),
                    hintText: 'https://...',
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppTheme.md),
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              boxShadow: AppTheme.coloredShadow(AppTheme.primary),
            ),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_business_rounded, size: 20),
              label: const Text('Add NGO Manually'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 52),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              onPressed: _submitManual,
            ),
          ),

          // ── Added NGOs list ─────────────────────────────────────────────────
          if (localOrgs.isNotEmpty) ...[
            const SizedBox(height: AppTheme.lg),
            Row(children: [
              Container(width: 3, height: 16,
                  decoration: BoxDecoration(gradient: AppTheme.primaryGradient,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(width: 6),
              Text('In-App NGOs (${localOrgs.length})', style: AppTheme.titleLarge),
            ]),
            const SizedBox(height: AppTheme.sm),
            ...localOrgs.map((org) => Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.sm),
              child: VCCard(
                child: Row(children: [
                  Container(
                    width: 44, height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: org.categoryColors),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.domain_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: AppTheme.md),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(org.name, style: AppTheme.titleMedium, overflow: TextOverflow.ellipsis),
                      Text('${org.location} · ${org.categoryLabel}',
                          style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                      if (org.ein > 0 && org.ein < 999999999)
                        Text('EIN: ${_formatEin(org.ein)}',
                            style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                    ),
                    child: Text('Active', style: AppTheme.labelSmall.copyWith(
                        color: AppTheme.success, fontWeight: FontWeight.w700)),
                  ),
                ]),
              ),
            )),
          ],
          const SizedBox(height: AppTheme.md),
        ],
      ),
    );
  }

  String _formatEin(int ein) {
    final s = ein.toString().padLeft(9, '0');
    return '${s.substring(0, 2)}-${s.substring(2)}';
  }
}

// ── Request card (pending) ────────────────────────────────────────────────────
class _RequestCard extends StatelessWidget {
  final HourRequest request;
  const _RequestCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('MMM d, yyyy').format(request.eventDate);
    final reqStr = DateFormat('MMM d · h:mm a').format(request.requestedAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.md),
      child: VCCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 42, height: 42,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    request.volunteerName.isNotEmpty
                        ? request.volunteerName[0].toUpperCase()
                        : 'V',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(request.volunteerName, style: AppTheme.titleMedium),
                  Text(request.volunteerEmail,
                      style: AppTheme.bodyMedium.copyWith(fontSize: 11)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppTheme.warning.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppTheme.radiusFull),
                  border: Border.all(color: AppTheme.warning.withValues(alpha: 0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.hourglass_top_rounded, size: 12, color: AppTheme.warning),
                  const SizedBox(width: 4),
                  Text('Pending', style: AppTheme.labelSmall.copyWith(
                      color: AppTheme.warning, fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
            const SizedBox(height: AppTheme.md),
            const Divider(height: 1),
            const SizedBox(height: AppTheme.md),
            _Row(Icons.volunteer_activism_outlined, request.opportunityTitle, AppTheme.primary),
            const SizedBox(height: 6),
            _Row(Icons.calendar_today_outlined, 'Event date: $dateStr', AppTheme.textSecondary),
            const SizedBox(height: 6),
            _Row(Icons.access_time_rounded,
                '${request.hoursRequested.toStringAsFixed(1)} hours requested', AppTheme.success),
            if (request.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              _Row(Icons.notes_rounded, request.notes, AppTheme.textSecondary),
            ],
            const SizedBox(height: 6),
            _Row(Icons.schedule_outlined, 'Requested: $reqStr', AppTheme.textHint),

            // ── Attached photo & certificate description ──────────────────────
            if (request.imagePath != null) ...[
              const SizedBox(height: AppTheme.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                child: Image.file(
                  File(request.imagePath!),
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              if (request.certificateDescription != null) ...[
                const SizedBox(height: AppTheme.sm),
                Container(
                  padding: const EdgeInsets.all(AppTheme.sm),
                  decoration: BoxDecoration(
                    color: AppTheme.success.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(color: AppTheme.success.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.verified_rounded,
                          size: 15, color: AppTheme.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Certificate detected',
                                style: AppTheme.labelSmall.copyWith(
                                    color: AppTheme.success,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(request.certificateDescription!,
                                style: AppTheme.bodyMedium
                                    .copyWith(fontSize: 12, height: 1.4)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: AppTheme.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.sm, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(
                        color: AppTheme.warning.withValues(alpha: 0.3)),
                  ),
                  child: Row(children: [
                    const Icon(Icons.image_rounded,
                        size: 14, color: AppTheme.warning),
                    const SizedBox(width: 6),
                    Text('Photo attached — no certificate detected',
                        style: AppTheme.bodyMedium.copyWith(fontSize: 12)),
                  ]),
                ),
              ],
            ],
            const SizedBox(height: AppTheme.md),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    side: BorderSide(color: AppTheme.error.withValues(alpha: 0.5)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                  ),
                  onPressed: () => _showRejectDialog(context, request.id),
                ),
              ),
              const SizedBox(width: AppTheme.sm),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppTheme.successGradient,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    boxShadow: AppTheme.coloredShadow(AppTheme.success),
                  ),
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.check_rounded, size: 16),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
                    ),
                    onPressed: () => _showApproveDialog(context, request),
                  ),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }

  void _showApproveDialog(BuildContext context, HourRequest req) {
    final hoursCtrl = TextEditingController(text: req.hoursRequested.toStringAsFixed(1));
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                gradient: AppTheme.successGradient,
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 10),
          const Text('Approve Request'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Volunteer: ${req.volunteerName}', style: AppTheme.titleMedium),
            Text(req.opportunityTitle, style: AppTheme.bodyMedium),
            const SizedBox(height: AppTheme.md),
            TextField(
              controller: hoursCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Hours to grant',
                prefixIcon: Icon(Icons.access_time_rounded),
              ),
            ),
            const SizedBox(height: AppTheme.sm),
            TextField(
              controller: noteCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Admin note (optional)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.success, foregroundColor: Colors.white),
            onPressed: () {
              final hrs = double.tryParse(hoursCtrl.text) ?? req.hoursRequested;
              context.read<HourRequestProvider>().approve(
                req.id,
                context.read<UserProvider>(),
                overrideHours: hrs,
                note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('${req.volunteerName} granted ${hrs.toStringAsFixed(1)}h'),
                  backgroundColor: AppTheme.success,
                ),
              );
            },
            child: const Text('Grant Hours'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(BuildContext context, String reqId) {
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.cancel_rounded, color: AppTheme.error, size: 18),
          ),
          const SizedBox(width: 10),
          const Text('Reject Request'),
        ]),
        content: TextField(
          controller: reasonCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reason for rejection (optional)',
            prefixIcon: Icon(Icons.comment_outlined),
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.error, foregroundColor: Colors.white),
            onPressed: () {
              context.read<HourRequestProvider>().reject(reqId, reason: reasonCtrl.text.trim());
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Request rejected.'), backgroundColor: AppTheme.error),
              );
            },
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }
}

// ── History tile ──────────────────────────────────────────────────────────────
class _HistoryTile extends StatelessWidget {
  final HourRequest request;
  const _HistoryTile({required this.request});

  @override
  Widget build(BuildContext context) {
    final approved = request.status == HourRequestStatus.approved;
    final color = approved ? AppTheme.success : AppTheme.error;
    final statusLabel = approved ? 'Approved' : 'Rejected';
    final statusIcon = approved ? Icons.check_circle_outline : Icons.cancel_outlined;
    final hoursLabel = approved
        ? '+${(request.approvedHours ?? request.hoursRequested).toStringAsFixed(1)}h granted'
        : 'Not granted';

    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.sm),
      child: VCCard(
        child: Row(children: [
          Container(
            width: 46, height: 46,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.25)),
            ),
            child: Center(child: Icon(statusIcon, size: 22, color: color)),
          ),
          const SizedBox(width: AppTheme.md),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(request.volunteerName, style: AppTheme.titleMedium),
              Text(request.opportunityTitle,
                  style: AppTheme.bodyMedium.copyWith(fontSize: 12),
                  overflow: TextOverflow.ellipsis),
              if (request.adminNote != null && request.adminNote!.isNotEmpty)
                Text('Note: ${request.adminNote}',
                    style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint, fontSize: 10),
                    maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(statusLabel,
                style: AppTheme.labelSmall.copyWith(color: color, fontWeight: FontWeight.w800)),
            Text(hoursLabel,
                style: AppTheme.labelSmall.copyWith(color: AppTheme.textHint)),
          ]),
        ]),
      ),
    );
  }
}

// ── Helper widgets ────────────────────────────────────────────────────────────
class _Row extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _Row(this.icon, this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Icon(icon, size: 14, color: color.withValues(alpha: 0.7)),
      const SizedBox(width: 6),
      Expanded(
          child: Text(text,
              style: AppTheme.bodyMedium.copyWith(fontSize: 12),
              maxLines: 2,
              overflow: TextOverflow.ellipsis)),
    ]);
  }
}

// ── Embeddable approvals tab (no Scaffold) ────────────────────────────────────
class AdminTabContent extends StatefulWidget {
  const AdminTabContent({super.key});

  @override
  State<AdminTabContent> createState() => _AdminTabContentState();
}

class _AdminTabContentState extends State<AdminTabContent>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HourRequestProvider>();

    return Column(
      children: [
        Container(
          color: AppTheme.primaryDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppTheme.md, AppTheme.md, AppTheme.md, AppTheme.sm),
                child: Row(children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                        gradient: AppTheme.primaryGradient,
                        borderRadius: BorderRadius.circular(9)),
                    child: const Icon(Icons.admin_panel_settings_rounded,
                        size: 18, color: Colors.white),
                  ),
                  const SizedBox(width: 10),
                  const Text('Admin Panel',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ]),
              ),
              _StatsBar(provider: provider),
              TabBar(
                controller: _tab,
                indicatorColor: AppTheme.rose,
                indicatorWeight: 3,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white54,
                isScrollable: true,
                labelStyle:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                tabs: [
                  Tab(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Pending'),
                      if (provider.pendingCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.rose,
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusFull),
                          ),
                          child: Text('${provider.pendingCount}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ]),
                  ),
                  const Tab(text: 'History'),
                  const Tab(text: 'Add Event'),
                  const Tab(text: 'Add NGO'),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _PendingList(provider: provider),
              _HistoryList(provider: provider),
              const _AddEventTab(),
              const _AddNgoTab(),
            ],
          ),
        ),
      ],
    );
  }
}
