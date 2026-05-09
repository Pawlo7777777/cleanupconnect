import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';
import '../../widgets/app_widgets.dart';

class OrganizerDashboard extends StatefulWidget {
  const OrganizerDashboard({super.key});

  @override
  State<OrganizerDashboard> createState() => _OrganizerDashboardState();
}

class _OrganizerDashboardState extends State<OrganizerDashboard> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) {
        context.read<EventProvider>().listenToOrganizerEvents(uid);
      }
    });
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final eventProvider = context.watch<EventProvider>();
    final events = eventProvider.organizerEvents;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppTheme.backgroundGray,
      drawer: _OrganizerDrawer(
        user: auth.user,
        auth: auth,
        onNavigate: (index) {
          setState(() => _currentIndex = index);
          Navigator.pop(context); // Close drawer after navigation
        },
      ),
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        backgroundColor: AppTheme.primaryGreen,
        foregroundColor: Colors.white,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: _openDrawer,
        ),
      ),
      body: _getCurrentPage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.primaryGreen.withOpacity(0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note, color: AppTheme.primaryGreen),
            label: 'My Events',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart, color: AppTheme.primaryGreen),
            label: 'Analytics',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person, color: AppTheme.primaryGreen),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: _currentIndex == 0
          ? FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.createEvent),
        backgroundColor: AppTheme.primaryGreen,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Event',
            style: TextStyle(
                color: Colors.white, fontWeight: FontWeight.w600)),
      )
          : null,
    );
  }

  String _getAppBarTitle() {
    switch (_currentIndex) {
      case 0:
        return 'My Events';
      case 1:
        return 'Analytics';
      case 2:
        return 'Profile';
      default:
        return 'Dashboard';
    }
  }

  Widget _getCurrentPage() {
    final auth = context.watch<AuthProvider>();
    final eventProvider = context.watch<EventProvider>();
    final events = eventProvider.organizerEvents;

    switch (_currentIndex) {
      case 0:
        return _MyEventsContent(
          events: events,
          isLoading: eventProvider.isLoading,
          onDelete: (eventId) => _deleteEvent(context, eventId),
          onViewVolunteers: (event) => _showVolunteersSheet(context, event),
        );
      case 1:
        return _AnalyticsContent(events: events);
      case 2:
        return _OrganizerProfileContent(auth: auth);
      default:
        return const SizedBox.shrink();
    }
  }

  Future<void> _deleteEvent(BuildContext context, String eventId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<EventProvider>().deleteEvent(eventId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Event deleted successfully'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showVolunteersSheet(BuildContext context, EventModel event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _VolunteersSheet(event: event),
    );
  }
}

// ─── My Events Content (without AppBar) ─────────────────────────────────────

class _MyEventsContent extends StatelessWidget {
  final List<EventModel> events;
  final bool isLoading;
  final Function(String) onDelete;
  final Function(EventModel) onViewVolunteers;

  const _MyEventsContent({
    required this.events,
    required this.isLoading,
    required this.onDelete,
    required this.onViewVolunteers,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          color: AppTheme.primaryGreen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello, ${auth.user?.name ?? 'Organizer'}!',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'You have ${events.length} event${events.length == 1 ? '' : 's'}',
                style: TextStyle(
                    color: Colors.white.withOpacity(0.85),
                    fontSize: 14),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _StatCard(
                  label: 'Total Events',
                  value: events.length.toString(),
                  icon: Icons.event,
                  color: AppTheme.primaryGreen),
              const SizedBox(width: 12),
              _StatCard(
                  label: 'Upcoming',
                  value: events
                      .where((e) => e.status == 'upcoming')
                      .length
                      .toString(),
                  icon: Icons.upcoming,
                  color: Colors.blue),
              const SizedBox(width: 12),
              _StatCard(
                  label: 'Total Volunteers',
                  value: events
                      .fold<int>(0, (sum, e) => sum + e.volunteerCount)
                      .toString(),
                  icon: Icons.group,
                  color: AppTheme.earthBrown),
            ],
          ),
        ),
        Expanded(
          child: isLoading
              ? const LoadingWidget(message: 'Loading your events...')
              : events.isEmpty
              ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.event_note,
                    size: 64, color: Colors.grey),
                const SizedBox(height: 16),
                const Text('No events yet',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Text('Tap + New Event to get started',
                    style: TextStyle(
                        color: Colors.grey.shade500)),
              ],
            ),
          )
              : ListView.builder(
            padding:
            const EdgeInsets.fromLTRB(16, 0, 16, 100),
            itemCount: events.length,
            itemBuilder: (context, index) {
              final event = events[index];
              return EventCard(
                event: event,
                actionButton: Column(
                  children: [
                    InkWell(
                      onTap: () => onViewVolunteers(event),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 12),
                        margin:
                        const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen
                              .withOpacity(0.06),
                          borderRadius:
                          BorderRadius.circular(8),
                          border: Border.all(
                              color: AppTheme.primaryGreen
                                  .withOpacity(0.2)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.group,
                                size: 16,
                                color: AppTheme.primaryGreen),
                            const SizedBox(width: 6),
                            Text(
                              '${event.volunteerCount}/${event.maxVolunteers} volunteers',
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.primaryGreen,
                                  fontWeight:
                                  FontWeight.w500),
                            ),
                            const Spacer(),
                            const Text('View all',
                                style: TextStyle(
                                    fontSize: 12,
                                    color:
                                    AppTheme.primaryGreen,
                                    fontWeight:
                                    FontWeight.w600)),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right,
                                size: 16,
                                color: AppTheme.primaryGreen),
                          ],
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context.push(
                                AppRoutes.editEvent,
                                extra: event),
                            icon: const Icon(Icons.edit,
                                size: 16),
                            label: const Text('Edit'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding:
                              const EdgeInsets.symmetric(
                                  vertical: 8),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                onDelete(event.id),
                            icon: const Icon(Icons.delete,
                                size: 16,
                                color: Colors.red),
                            label: const Text('Delete',
                                style: TextStyle(
                                    color: Colors.red)),
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size.zero,
                              padding:
                              const EdgeInsets.symmetric(
                                  vertical: 8),
                              side: const BorderSide(
                                  color: Colors.red),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Analytics Content (without AppBar) ─────────────────────────────────────

class _AnalyticsContent extends StatelessWidget {
  final List<EventModel> events;
  const _AnalyticsContent({required this.events});

  @override
  Widget build(BuildContext context) {
    final totalEvents = events.length;
    final upcomingEvents = events.where((e) => e.status == 'upcoming').length;
    final ongoingEvents = events.where((e) => e.status == 'ongoing').length;
    final completedEvents =
        events.where((e) => e.status == 'completed').length;
    final cancelledEvents =
        events.where((e) => e.status == 'cancelled').length;
    final totalVolunteers =
    events.fold<int>(0, (sum, e) => sum + e.volunteerCount);
    final averageVolunteersPerEvent =
    totalEvents > 0 ? totalVolunteers / totalEvents : 0;
    final mostPopularEvent = events.isEmpty
        ? null
        : events
        .reduce((a, b) => a.volunteerCount > b.volunteerCount ? a : b);

    return events.isEmpty
        ? Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.analytics_outlined,
              size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          const Text('No data yet',
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text('Create events to see analytics',
              style: TextStyle(color: Colors.grey.shade500)),
        ],
      ),
    )
        : SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _AnalyticsCard(
                  title: 'Total Events',
                  value: '$totalEvents',
                  icon: Icons.event,
                  color: AppTheme.primaryGreen),
              _AnalyticsCard(
                  title: 'Total Volunteers',
                  value: '$totalVolunteers',
                  icon: Icons.people,
                  color: Colors.blue),
              _AnalyticsCard(
                  title: 'Avg Volunteers/Event',
                  value:
                  averageVolunteersPerEvent.toStringAsFixed(1),
                  icon: Icons.calculate,
                  color: Colors.purple),
              _AnalyticsCard(
                  title: 'Completion Rate',
                  value: totalEvents > 0
                      ? '${((completedEvents / totalEvents) * 100).toStringAsFixed(0)}%'
                      : '0%',
                  icon: Icons.insights,
                  color: Colors.teal),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Event Status',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                _StatusRow(
                    label: 'Upcoming',
                    count: upcomingEvents,
                    total: totalEvents,
                    color: Colors.blue),
                const SizedBox(height: 12),
                _StatusRow(
                    label: 'Ongoing',
                    count: ongoingEvents,
                    total: totalEvents,
                    color: Colors.orange),
                const SizedBox(height: 12),
                _StatusRow(
                    label: 'Completed',
                    count: completedEvents,
                    total: totalEvents,
                    color: Colors.green),
                const SizedBox(height: 12),
                _StatusRow(
                    label: 'Cancelled',
                    count: cancelledEvents,
                    total: totalEvents,
                    color: Colors.red),
              ],
            ),
          ),
          const SizedBox(height: 24),
          if (mostPopularEvent != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 2))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('🏆 Most Popular Event',
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(mostPopularEvent.title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(
                      '${mostPopularEvent.volunteerCount} volunteers joined',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─── Organizer Profile Content (without AppBar) ─────────────────────────────

class _OrganizerProfileContent extends StatefulWidget {
  final AuthProvider auth;
  const _OrganizerProfileContent({required this.auth});

  @override
  State<_OrganizerProfileContent> createState() => _OrganizerProfileContentState();
}

class _OrganizerProfileContentState extends State<_OrganizerProfileContent> {
  bool _isUploadingPhoto = false;

  Future<void> _pickAndUploadPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 16),
            const Text('Choose photo source',
                style:
                TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ListTile(
              leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE8F5E9),
                  child: Icon(Icons.photo_library_outlined,
                      color: AppTheme.primaryGreen)),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE3F2FD),
                  child: Icon(Icons.camera_alt_outlined,
                      color: Colors.blue)),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 512,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploadingPhoto = true);

    try {
      final cloudinary = CloudinaryService();
      final url = await cloudinary.uploadImage(File(picked.path));

      if (!mounted) return;

      if (url != null) {
        final success = await widget.auth.updatePhotoUrl(url);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  success ? 'Photo updated!' : 'Failed to update photo'),
              backgroundColor:
              success ? AppTheme.primaryGreen : Colors.red,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Upload failed. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error: $e'),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.auth.user;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor:
                      AppTheme.primaryGreen.withOpacity(0.1),
                      backgroundImage: user?.photoUrl != null
                          ? NetworkImage(user!.photoUrl!)
                          : null,
                      child: _isUploadingPhoto
                          ? const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                            color: AppTheme.primaryGreen,
                            strokeWidth: 2.5),
                      )
                          : user?.photoUrl == null
                          ? Text(
                        (user?.name ?? 'O')[0].toUpperCase(),
                        style: const TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen),
                      )
                          : null,
                    ),
                    GestureDetector(
                      onTap: _isUploadingPhoto
                          ? null
                          : _pickAndUploadPhoto,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: _isUploadingPhoto
                              ? Colors.grey
                              : AppTheme.primaryGreen,
                          shape: BoxShape.circle,
                          border:
                          Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _isUploadingPhoto ? null : _pickAndUploadPhoto,
                  child: Text(
                    _isUploadingPhoto
                        ? 'Uploading…'
                        : 'Tap to change photo',
                    style: TextStyle(
                        fontSize: 12,
                        color: _isUploadingPhoto
                            ? Colors.grey
                            : AppTheme.primaryGreen,
                        fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user?.name ?? 'Organizer',
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(user?.email ?? '',
                    style: TextStyle(
                        fontSize: 14, color: Colors.grey.shade600)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('Organizer',
                      style: TextStyle(
                          color: AppTheme.primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2))
              ],
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.edit,
                      color: AppTheme.primaryGreen),
                  title: const Text('Edit Profile'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      _showEditProfileSheet(context, widget.auth),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.lock,
                      color: AppTheme.primaryGreen),
                  title: const Text('Change Password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () =>
                      _showChangePasswordSheet(context, widget.auth),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading:
                  const Icon(Icons.logout, color: Colors.red),
                  title: const Text('Sign Out',
                      style: TextStyle(color: Colors.red)),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Sign out?'),
                        content: const Text(
                            'Are you sure you want to sign out?'),
                        actions: [
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () =>
                                  Navigator.pop(context, true),
                              child: const Text('Sign out',
                                  style:
                                  TextStyle(color: Colors.red))),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      await widget.auth.signOut();
                      if (context.mounted)
                        context.go(AppRoutes.login);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProfileSheet(BuildContext context, AuthProvider auth) {
    final nameController = TextEditingController(text: auth.user?.name ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text('Edit Profile',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      autofocus: true, // This helps focus the field
                      decoration: InputDecoration(
                        labelText: 'Full Name',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(sheetCtx),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              final newName = nameController.text.trim();
                              if (newName.isNotEmpty) {
                                final success =
                                await auth.updateProfile(name: newName);
                                if (sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(success
                                          ? 'Profile updated!'
                                          : 'Failed to update'),
                                      backgroundColor: success
                                          ? AppTheme.primaryGreen
                                          : Colors.red,
                                    ),
                                  );
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Save Changes'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20), // Extra padding at bottom
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showChangePasswordSheet(BuildContext context, AuthProvider auth) {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) {
        bool obscureCurrent = true;
        bool obscureNew = true;
        bool obscureConfirm = true;
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (_, setSheetState) => Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: DraggableScrollableSheet(
              initialChildSize: 0.85, // Increased from default
              minChildSize: 0.5,
              maxChildSize: 0.95,
              expand: false,
              builder: (_, scrollController) => SingleChildScrollView(
                controller: scrollController,
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        const Icon(Icons.lock_outline,
                            color: AppTheme.primaryGreen, size: 22),
                        const SizedBox(width: 8),
                        const Text('Change Password',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    TextField(
                      controller: currentCtrl,
                      obscureText: obscureCurrent,
                      decoration: InputDecoration(
                        labelText: 'Current Password',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(obscureCurrent
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () => setSheetState(
                                  () => obscureCurrent = !obscureCurrent),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: newCtrl,
                      obscureText: obscureNew,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        helperText: 'At least 6 characters',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(obscureNew
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () =>
                              setSheetState(() => obscureNew = !obscureNew),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: confirmCtrl,
                      obscureText: obscureConfirm,
                      decoration: InputDecoration(
                        labelText: 'Confirm New Password',
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10)),
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(obscureConfirm
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () => setSheetState(
                                  () => obscureConfirm = !obscureConfirm),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSubmitting
                                ? null
                                : () => Navigator.pop(sheetCtx),
                            style: OutlinedButton.styleFrom(
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSubmitting
                                ? null
                                : () async {
                              final current = currentCtrl.text.trim();
                              final newPass = newCtrl.text.trim();
                              final confirm = confirmCtrl.text.trim();

                              String? validationError;
                              if (current.isEmpty ||
                                  newPass.isEmpty ||
                                  confirm.isEmpty) {
                                validationError =
                                'Please fill in all fields';
                              } else if (newPass.length < 6) {
                                validationError =
                                'New password must be at least 6 characters';
                              } else if (newPass != confirm) {
                                validationError =
                                'New passwords do not match';
                              } else if (current == newPass) {
                                validationError =
                                'New password must differ from current';
                              }

                              if (validationError != null) {
                                ScaffoldMessenger.of(context)
                                    .showSnackBar(SnackBar(
                                  content: Text(validationError),
                                  backgroundColor: Colors.orange,
                                ));
                                return;
                              }

                              setSheetState(
                                      () => isSubmitting = true);

                              try {
                                final success =
                                await auth.changePassword(
                                  currentPassword: current,
                                  newPassword: newPass,
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(
                                    content: Text(success
                                        ? 'Password changed successfully!'
                                        : 'Failed to change password'),
                                    backgroundColor: success
                                        ? AppTheme.primaryGreen
                                        : Colors.red,
                                  ));
                                }
                              } catch (e) {
                                if (sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                  ScaffoldMessenger.of(context)
                                      .showSnackBar(SnackBar(
                                    content: Text(e.toString()),
                                    backgroundColor: Colors.red,
                                  ));
                                }
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryGreen,
                              foregroundColor: Colors.white,
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                            child: isSubmitting
                                ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2))
                                : const Text('Update Password'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16), // Extra bottom padding
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Rest of the helper widgets remain the same ──────────────────────────────

class _VolunteersSheet extends StatefulWidget {
  final EventModel event;
  const _VolunteersSheet({required this.event});

  @override
  State<_VolunteersSheet> createState() => _VolunteersSheetState();
}

class _VolunteersSheetState extends State<_VolunteersSheet> {
  List<Map<String, dynamic>> _volunteers = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadVolunteers();
  }

  Future<void> _loadVolunteers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final eventProvider = context.read<EventProvider>();
      final volunteerIds = widget.event.volunteerList;
      if (volunteerIds.isEmpty) {
        setState(() {
          _volunteers = [];
          _isLoading = false;
        });
        return;
      }
      final result = await eventProvider.getVolunteers(volunteerIds);
      setState(() {
        _volunteers = result;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load volunteers.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, scrollController) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.group,
                          color: AppTheme.primaryGreen, size: 22),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Volunteers',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                      IconButton(
                        onPressed: _loadVolunteers,
                        icon: const Icon(Icons.refresh, size: 20),
                        color: Colors.grey.shade600,
                        tooltip: 'Refresh',
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(event.title,
                      style: TextStyle(
                          fontSize: 13, color: Colors.grey.shade600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _CountBadge(
                          label: 'Joined',
                          count: event.volunteerCount,
                          color: AppTheme.primaryGreen),
                      const SizedBox(width: 8),
                      _CountBadge(
                          label: 'Spots Left',
                          count: event.spotsLeft,
                          color: event.isFull ? Colors.red : Colors.blue),
                      const SizedBox(width: 8),
                      _CountBadge(
                          label: 'Max',
                          count: event.maxVolunteers,
                          color: Colors.grey.shade600),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline,
                        color: Colors.red.shade300, size: 48),
                    const SizedBox(height: 12),
                    Text(_error!,
                        style: TextStyle(
                            color: Colors.grey.shade600)),
                    const SizedBox(height: 12),
                    TextButton.icon(
                      onPressed: _loadVolunteers,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
                  : _volunteers.isEmpty
                  ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.person_off_outlined,
                        size: 56,
                        color: Colors.grey.shade400),
                    const SizedBox(height: 16),
                    const Text('No volunteers yet',
                        style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500)),
                    const SizedBox(height: 6),
                    Text(
                        'Share the event to attract volunteers.',
                        style: TextStyle(
                            color: Colors.grey.shade500)),
                  ],
                ),
              )
                  : ListView.separated(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(
                    vertical: 8, horizontal: 16),
                itemCount: _volunteers.length,
                separatorBuilder: (_, __) =>
                const Divider(height: 1, indent: 56),
                itemBuilder: (_, index) => _VolunteerTile(
                  volunteer: _volunteers[index],
                  index: index,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _VolunteerTile extends StatelessWidget {
  final Map<String, dynamic> volunteer;
  final int index;
  const _VolunteerTile({required this.volunteer, required this.index});

  @override
  Widget build(BuildContext context) {
    final name = (volunteer['name'] as String?) ?? 'Unknown';
    final email = (volunteer['email'] as String?) ?? '';
    final photoUrl = volunteer['photoUrl'] as String?;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return ListTile(
      contentPadding:
      const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: AppTheme.primaryGreen.withOpacity(0.12),
        backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
        child: photoUrl == null
            ? Text(initial,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryGreen,
                fontSize: 16))
            : null,
      ),
      title: Text(name,
          style:
          const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: email.isNotEmpty
          ? Text(email,
          style:
          TextStyle(fontSize: 12, color: Colors.grey.shade500))
          : null,
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('#${index + 1}',
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade600,
                fontWeight: FontWeight.w500)),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  const _CountBadge(
      {required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: RichText(
        text: TextSpan(children: [
          TextSpan(
              text: '$count ',
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13)),
          TextSpan(
              text: label,
              style: TextStyle(color: color, fontSize: 11)),
        ]),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard(
      {required this.label,
        required this.value,
        required this.icon,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: color)),
            Text(label,
                style: TextStyle(
                    fontSize: 11, color: Colors.grey.shade500),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _AnalyticsCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _AnalyticsCard(
      {required this.title,
        required this.value,
        required this.icon,
        required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color)),
          const SizedBox(height: 4),
          Text(title,
              style: TextStyle(
                  fontSize: 11, color: Colors.grey.shade600),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final int count;
  final int total;
  final Color color;

  const _StatusRow(
      {required this.label,
        required this.count,
        required this.total,
        required this.color});

  @override
  Widget build(BuildContext context) {
    final percentage = total > 0 ? (count / total) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontSize: 14)),
            Text(
                '$count (${(percentage * 100).toStringAsFixed(0)}%)',
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: Colors.grey.shade100,
            color: color,
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _OrganizerDrawer extends StatelessWidget {
  final dynamic user;
  final AuthProvider auth;
  final Function(int) onNavigate;

  const _OrganizerDrawer({
    required this.user,
    required this.auth,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              color: AppTheme.primaryGreen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white.withOpacity(0.25),
                    backgroundImage: user?.photoUrl != null
                        ? NetworkImage(user!.photoUrl!)
                        : null,
                    child: user?.photoUrl == null
                        ? Text(
                      (user?.name ?? 'O')[0].toUpperCase(),
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white),
                    )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(user?.name ?? 'Organizer',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(user?.email ?? '',
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.8),
                          fontSize: 13)),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Organizer',
                        style: TextStyle(
                            color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _DrawerItem(
                icon: Icons.event_note_outlined,
                label: 'My Events',
                onTap: () => onNavigate(0)),
            _DrawerItem(
                icon: Icons.bar_chart_outlined,
                label: 'Analytics',
                onTap: () => onNavigate(1)),
            _DrawerItem(
              icon: Icons.add,
              label: 'Create Event',
              onTap: () {
                Navigator.pop(context);
                context.push(AppRoutes.createEvent);
              },
            ),
            const Divider(height: 32),
            _DrawerItem(
                icon: Icons.person_outline,
                label: 'Profile',
                onTap: () => onNavigate(2)),
            _DrawerItem(
              icon: Icons.logout,
              label: 'Sign out',
              color: Colors.red,
              onTap: () async {
                Navigator.pop(context); // Close drawer

                final router = GoRouter.of(context); // ✅ Capture before async gap

                final shouldSignOut = await showDialog<bool>(
                  context: context,
                  barrierDismissible: true,
                  builder: (BuildContext dialogContext) {
                    return Dialog(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.logout, color: Colors.red, size: 30),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Sign Out',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Are you sure you want to sign out of your account?',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey, fontSize: 14),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => Navigator.pop(dialogContext, false),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      side: BorderSide(color: Colors.grey.shade300),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text(
                                      'Cancel',
                                      style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w500),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () => Navigator.pop(dialogContext, true),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 14),
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: const Text('Log Out', style: TextStyle(fontWeight: FontWeight.w600)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );

                if (shouldSignOut == true) {
                  await auth.signOut();
                  router.go(AppRoutes.login); // ✅ Use captured router
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _DrawerItem(
      {required this.icon,
        required this.label,
        required this.onTap,
        this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.black87;
    return ListTile(
      leading: Icon(icon, color: c, size: 22),
      title: Text(label, style: TextStyle(color: c, fontSize: 14)),
      onTap: onTap,
      horizontalTitleGap: 4,
      dense: true,
    );
  }
}