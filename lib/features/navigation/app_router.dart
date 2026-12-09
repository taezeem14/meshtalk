import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:meshtalk/design_system/design_system.dart';
import 'package:meshtalk/features/app_state/mesh_app_controller.dart';
import 'package:meshtalk/features/chat/chat_screen.dart';
import 'package:meshtalk/features/chat/conversations_screen.dart';
import 'package:meshtalk/features/contacts/add_contact_qr_screen.dart';
import 'package:meshtalk/features/contacts/contacts_screen.dart';
import 'package:meshtalk/features/contacts/verify_contact_screen.dart';
import 'package:meshtalk/features/mesh_status/mesh_status_screen.dart';
import 'package:meshtalk/features/onboarding/create_identity_screen.dart';
import 'package:meshtalk/features/onboarding/onboarding_screen.dart';
import 'package:meshtalk/features/onboarding/permissions_screen.dart';
import 'package:meshtalk/features/onboarding/splash_screen.dart';
import 'package:meshtalk/features/security/security_screen.dart';
import 'package:meshtalk/features/settings/battery_guide_screen.dart';
import 'package:meshtalk/features/settings/developer_log_screen.dart';
import 'package:meshtalk/features/settings/settings_screen.dart';

/// Builds the application's [GoRouter] with a bottom-navigation shell route
/// and automatic onboarding / identity redirect guards.
GoRouter buildMeshTalkRouter(
  MeshAppController controller, {
  bool enableCameraScanner = true,
}) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: controller,
    redirect: (context, state) {
      final appState = controller.state;
      final loc = state.matchedLocation;

      if (!appState.isInitialized) {
        return loc == '/splash' ? null : '/splash';
      }

      final isSetupRoute =
          loc == '/onboarding' ||
          loc == '/permissions' ||
          loc == '/create-identity';

      if (!appState.hasIdentity) {
        if (loc == '/splash' || !isSetupRoute) {
          return '/onboarding';
        }
        return null;
      }

      if (loc == '/splash' || isSetupRoute) {
        return '/chats';
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/permissions',
        builder: (context, state) => const PermissionsScreen(),
      ),
      GoRoute(
        path: '/create-identity',
        builder: (context, state) => const CreateIdentityScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _MeshBottomNavShell(navigationShell: navigationShell);
        },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/chats',
                builder: (context, state) => const ConversationsScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: ':contactId',
                    builder: (context, state) => ChatScreen(
                      contactId: state.pathParameters['contactId'] ?? '',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/contacts',
                builder: (context, state) => const ContactsScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'add',
                    builder: (context, state) => AddContactQrScreen(
                      enableCameraScanner: enableCameraScanner,
                    ),
                  ),
                  GoRoute(
                    path: ':contactId/verify',
                    builder: (context, state) => VerifyContactScreen(
                      contactId: state.pathParameters['contactId'] ?? '',
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/mesh',
                builder: (context, state) => const MeshStatusScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsScreen(),
                routes: <RouteBase>[
                  GoRoute(
                    path: 'security',
                    builder: (context, state) => const SecurityScreen(),
                  ),
                  GoRoute(
                    path: 'battery',
                    builder: (context, state) => const BatteryGuideScreen(),
                  ),
                  GoRoute(
                    path: 'developer',
                    builder: (context, state) => const DeveloperLogScreen(),
                  ),
                  GoRoute(
                    path: 'gallery',
                    builder: (context, state) =>
                        const DesignSystemGalleryScreen(),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

class _MeshBottomNavShell extends StatelessWidget {
  const _MeshBottomNavShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.forum_outlined),
            selectedIcon: Icon(Icons.forum_rounded),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Contacts',
          ),
          NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub_rounded),
            label: 'Mesh',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
