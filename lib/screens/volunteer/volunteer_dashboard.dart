import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/event_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/event_provider.dart';
import '../../utils/app_routes.dart';
import '../../utils/app_theme.dart';
import '../../widgets/app_widgets.dart';

class VolunteerDashboard extends StatefulWidget {
  const VolunteerDashboard({super.key});

  @override
  State<VolunteerDashboard> createState() => _VolunteerDashboardState();
}

class _VolunteerDashboardState extends State<VolunteerDashboard> {
  int _currentIndex = 0;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventProvider>().listenToEvents();
      _loadJoinedEvents();

      // Also load joined events immediately if user exists
      final auth = context.read<AuthProvider>();
      if (auth.user != null && auth.user!.joinedEventIds.isNotEmpty) {
        context.read<EventProvider>().listenToJoinedEvents(
          auth.user!.joinedEventIds,
        );
      }
    });
  }
  void _loadJoinedEvents() {
    final auth = context.read<AuthProvider>();
    if (auth.user != null) {
      print('Loading joined events for user: ${auth.user!.uid}');
      print('Joined event IDs: ${auth.user!.joinedEventIds}');
      context.read<EventProvider>().listenToJoinedEvents(
        auth.user!.joinedEventIds,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final eventProvider = context.watch<EventProvider>();
    final allEvents = eventProvider.events;

    // Use joinedEventIds from the local UserModel (kept in sync by EventProvider)
    final myEventIds = auth.user?.joinedEventIds ?? [];

    // Filter from allEvents (upcoming) first, then fall back to joinedEvents
    // stream so events of any status appear in My Events tab.
    final myEvents = eventProvider.joinedEvents;
    // Debug print to check what's happening
    print('Joined events count: ${myEvents.length}');
    print('Joined event IDs from user: ${auth.user?.joinedEventIds}');
    final user = auth.user;

    final pages = [
      _BrowseTab(
        events: allEvents,
        isLoading: eventProvider.isLoading,
        userId: auth.user?.uid ?? '',
      ),
      _MyEventsTab(
        events: myEvents,
        isLoading: eventProvider.isJoinedLoading, // Use this properly
        userId: auth.user?.uid ?? '',
      ),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundGray,
      drawer: _VolunteerDrawer(user: auth.user, auth: auth),
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) {
          setState(() => _currentIndex = i);
          // Refresh joined events when tab is selected
          if (i == 1 && auth.user != null) {
            // Force refresh by calling listenToJoinedEvents again
            _loadJoinedEvents();
          }
        },
        backgroundColor: Colors.white,
        indicatorColor: AppTheme.primaryGreen.withOpacity(0.12),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore, color: AppTheme.primaryGreen),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark, color: AppTheme.primaryGreen),
            label: 'My Events',
          ),
        ],
      ),
    );
  }
}

// ─── Drawer ───────────────────────────────────────────────────────────────────

class _VolunteerDrawer extends StatelessWidget {
  final dynamic user;
  final AuthProvider auth;

  const _VolunteerDrawer({required this.user, required this.auth});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile header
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
                      (user?.name ?? 'V')[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    user?.name ?? 'Volunteer',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Volunteer',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            _DrawerItem(
              icon: Icons.explore_outlined,
              label: 'Explore events',
              onTap: () => Navigator.pop(context),
            ),
            _DrawerItem(
              icon: Icons.bookmark_border,
              label: 'My events',
              onTap: () => Navigator.pop(context),
            ),
            _DrawerItem(
              icon: Icons.search,
              label: 'Search',
              onTap: () {
                Navigator.pop(context);
                context.push(AppRoutes.browseEvents);
              },
            ),

            const Divider(height: 32),

            _DrawerItem(
              icon: Icons.notifications_outlined,
              label: 'Notifications',
              onTap: () {
                Navigator.pop(context);
                context.push(AppRoutes.notifications);
              },
            ),
            _DrawerItem(
              icon: Icons.person_outline,
              label: 'Profile',
              onTap: () {
                Navigator.pop(context);
                context.push(AppRoutes.profile);
              },
            ),
            _DrawerItem(
              icon: Icons.logout,
              label: 'Sign out',
              color: Colors.red,
              onTap: () async {
                Navigator.pop(context); // Close drawer

                final router = GoRouter.of(context); // ✅ Capture router before async gap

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
                                      style: TextStyle(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w500,
                                      ),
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
                                    child: const Text(
                                      'Log Out',
                                      style: TextStyle(fontWeight: FontWeight.w600),
                                    ),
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
                  try {
                    await auth.signOut();
                    router.go(AppRoutes.login); // ✅ Use captured router, no context.mounted check needed
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error signing out: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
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

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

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

// ─── Browse Tab ───────────────────────────────────────────────────────────────

class _BrowseTab extends StatelessWidget {
  final List<EventModel> events;
  final bool isLoading;
  final String userId;

  const _BrowseTab({
    required this.events,
    required this.isLoading,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 140,
          floating: false,
          pinned: true,
          backgroundColor: AppTheme.primaryGreen,
          leading: Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: () => context.push(AppRoutes.browseEvents),
            ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            titlePadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            title: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, ${auth.user?.name?.split(' ').first ?? 'Volunteer'} 👋',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const Text(
                  'Find events near you',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        // Stats row
        SliverToBoxAdapter(
          child: Container(
            color: AppTheme.primaryGreen,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Row(
              children: [
                _StatChip(
                  icon: Icons.event_available,
                  label: '${events.length} upcoming',
                ),
                const SizedBox(width: 8),
                _StatChip(
                  icon: Icons.volunteer_activism,
                  label: '${auth.user?.joinedEventIds.length ?? 0} joined',
                ),
              ],
            ),
          ),
        ),

        if (isLoading)
          const SliverFillRemaining(
            child: LoadingWidget(message: 'Loading events...'),
          )
        else if (events.isEmpty)
          const SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_available, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    'No upcoming events',
                    style:
                    TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Check back later for new clean-up events',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final event = events[index];
                  final isJoined = event.hasVolunteer(userId);
                  return _EnhancedEventCard(
                    event: event,
                    isJoined: isJoined,
                    userId: userId,
                  );
                },
                childCount: events.length,
              ),
            ),
          ),
      ],
    );
  }
}

// ─── My Events Tab ────────────────────────────────────────────────────────────

class _MyEventsTab extends StatelessWidget {
  final List<EventModel> events;
  final bool isLoading;
  final String userId;

  const _MyEventsTab({
    required this.events,
    required this.isLoading,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppTheme.primaryGreen,
          leading: Builder(
            builder: (ctx) => IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: () => Scaffold.of(ctx).openDrawer(),
            ),
          ),
          title: const Text(
            'My Events',
            style:
            TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),

        if (isLoading)
          const SliverFillRemaining(
            child: LoadingWidget(message: 'Loading your events...'),
          )
        else if (events.isEmpty)
          SliverFillRemaining(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.volunteer_activism,
                        size: 40, color: AppTheme.primaryGreen),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'No events joined yet',
                    style: TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Browse events and join a clean-up near you!',
                    style: TextStyle(color: Colors.grey),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                    (context, index) {
                  final event = events[index];
                  return _EnhancedEventCard(
                    event: event,
                    isJoined: true,
                    userId: userId,
                    showLeave: true,
                  );
                },
                childCount: events.length,
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Enhanced Event Card ──────────────────────────────────────────────────────

class _EnhancedEventCard extends StatelessWidget {
  final EventModel event;
  final bool isJoined;
  final String userId;
  final bool showLeave;

  const _EnhancedEventCard({
    required this.event,
    required this.isJoined,
    required this.userId,
    this.showLeave = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo or placeholder header
          ClipRRect(
            borderRadius:
            const BorderRadius.vertical(top: Radius.circular(16)),
            child: event.photoUrl != null
                ? Image.network(
              event.photoUrl!,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _PlaceholderHeader(),
            )
                : _PlaceholderHeader(),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status + joined badge row
                Row(
                  children: [
                    _StatusBadge(status: event.status),
                    const Spacer(),
                    if (isJoined)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.check_circle,
                                size: 12, color: AppTheme.primaryGreen),
                            SizedBox(width: 4),
                            Text(
                              'Joined',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // Title
                Text(
                  event.title,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Info rows
                _InfoRow(
                    icon: Icons.location_on_outlined, text: event.location),
                const SizedBox(height: 4),
                _InfoRow(
                  icon: Icons.calendar_today_outlined,
                  text: _formatDate(event.eventDate),
                ),
                const SizedBox(height: 4),
                _InfoRow(
                  icon: Icons.people_outline,
                  text: event.isFull
                      ? 'Full (${event.volunteerCount}/${event.maxVolunteers})'
                      : '${event.spotsLeft} spots left',
                  color: event.isFull ? Colors.red : null,
                ),
                const SizedBox(height: 12),

                // Volunteer progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: event.volunteerCount / event.maxVolunteers,
                    backgroundColor: Colors.grey.shade100,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      event.isFull ? Colors.red : AppTheme.primaryGreen,
                    ),
                    minHeight: 4,
                  ),
                ),
                const SizedBox(height: 12),

                // Action button
                showLeave
                    ? _LeaveButton(event: event, userId: userId)
                    : _JoinButton(
                    event: event, isJoined: isJoined, userId: userId),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class _PlaceholderHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 140,
      width: double.infinity,
      color: AppTheme.primaryGreen.withOpacity(0.1),
      child: const Icon(Icons.eco, size: 48, color: AppTheme.primaryGreen),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _InfoRow({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Colors.grey.shade600;
    return Row(
      children: [
        Icon(icon, size: 14, color: c),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 13, color: c),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (status) {
      case 'ongoing':
        bg = Colors.blue.shade50;
        fg = Colors.blue.shade700;
        break;
      case 'completed':
        bg = Colors.grey.shade100;
        fg = Colors.grey.shade600;
        break;
      case 'cancelled':
        bg = Colors.red.shade50;
        fg = Colors.red.shade700;
        break;
      default:
        bg = AppTheme.primaryGreen.withOpacity(0.1);
        fg = AppTheme.primaryGreen;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration:
      BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        status[0].toUpperCase() + status.substring(1),
        style:
        TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  final EventModel event;
  final bool isJoined;
  final String userId;

  const _JoinButton(
      {required this.event, required this.isJoined, required this.userId});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: isJoined || event.isFull
            ? null
            : () async {
          final success = await context
              .read<EventProvider>()
              .joinEvent(event.id, userId);
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(success
                  ? 'You joined "${event.title}"!'
                  : 'Failed to join.'),
              backgroundColor:
              success ? AppTheme.primaryGreen : Colors.red,
            ));
          }
        },
        icon:
        Icon(isJoined ? Icons.check : Icons.volunteer_activism, size: 16),
        label: Text(isJoined
            ? 'Joined'
            : event.isFull
            ? 'Event full'
            : 'Join event'),
        style: ElevatedButton.styleFrom(
          backgroundColor:
          isJoined ? Colors.grey.shade300 : AppTheme.primaryGreen,
          foregroundColor:
          isJoined ? Colors.grey.shade600 : Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class _LeaveButton extends StatelessWidget {
  final EventModel event;
  final String userId;

  const _LeaveButton({required this.event, required this.userId});

  @override
  Widget build(BuildContext context) {
    // Don't show leave button for completed or cancelled events
    if (event.status == 'completed' || event.status == 'cancelled') {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.check_circle, size: 16),
          label: Text(event.status == 'completed' ? 'Completed' : 'Cancelled'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.grey.shade300,
            foregroundColor: Colors.grey.shade600,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (_) => AlertDialog(
              title: const Text('Leave event?'),
              content: Text('Are you sure you want to leave "${event.title}"?'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Leave',
                        style: TextStyle(color: Colors.red))),
              ],
            ),
          );
          if (confirm == true && context.mounted) {
            final success = await context.read<EventProvider>().leaveEvent(event.id, userId);
            if (context.mounted && success) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Successfully left the event'),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
        },
        icon: const Icon(Icons.exit_to_app, size: 16, color: Colors.red),
        label: const Text('Leave event'),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red,
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _StatChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}