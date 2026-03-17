import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/router/app_router.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    String getInitial() {
      if (user?.displayName != null && user!.displayName!.isNotEmpty) {
        return user.displayName![0].toUpperCase();
      } else if (user?.email != null && user!.email!.isNotEmpty) {
        return user.email![0].toUpperCase();
      }
      return 'G';
    }

    return Drawer(
      child: Column(
        children: [
          UserAccountsDrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF5A52D5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: ClipOval(
                child: user?.photoURL != null
                    ? Image.network(
                        user!.photoURL!,
                        width: 90, height: 90, fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          alignment: Alignment.center,
                          color: const Color(0xFF6C63FF),
                          child: Text(getInitial(),
                              style: const TextStyle(fontSize: 32, color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                      )
                    : Container(
                        alignment: Alignment.center,
                        width: double.infinity, height: double.infinity,
                        color: const Color(0xFF6C63FF),
                        child: Text(getInitial(),
                            style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
              ),
            ),
            accountName: Text(user?.displayName ?? 'Guest User',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            accountEmail: Text(user?.email ?? 'guest@example.com',
                style: const TextStyle(fontSize: 14)),
          ),

          ListTile(
            leading: const Icon(Icons.home, color: Color(0xFF6C63FF)),
            title: const Text('Home', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacementNamed(context, AppRouter.home);
            },
          ),
          ListTile(
            leading: const Icon(Icons.favorite, color: Color(0xFF6C63FF)),
            title: const Text('Favourites', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRouter.favourites);
            },
          ),
          ListTile(
            leading: const Icon(Icons.search, color: Color(0xFF6C63FF)),
            title: const Text('Search', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRouter.search);
            },
          ),
          ListTile(
            leading: const Icon(Icons.info, color: Color(0xFF6C63FF)),
            title: const Text('About', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, AppRouter.about);
            },
          ),

          const Spacer(),
          const Divider(thickness: 1),

          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Log Out',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: Colors.red)),
            onTap: () async {
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to logout?'),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel')),
                    ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade100),
                        child: const Text('Logout', style: TextStyle(color: Colors.red))),
                  ],
                ),
              );

              if (shouldLogout == true) {
                if (!context.mounted) return;
                showDialog(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const Center(child: CircularProgressIndicator()),
                );
                try {
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  Navigator.pushNamedAndRemoveUntil(context, AppRouter.login, (route) => false);
                } catch (e) {
                  if (!context.mounted) return;
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Logout failed: $e'), backgroundColor: Colors.red),
                  );
                }
              }
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
