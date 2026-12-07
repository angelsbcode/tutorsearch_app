import '../core_theme.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';

class AccountHeader extends StatelessWidget {
  const AccountHeader({
    super.key,
    required this.onSignOut,
    required this.signingOut,
    this.foregroundColor = AppColors.textoPrincipal,
    this.onEditProfile,
    this.onSwitchMode,
  });

  final VoidCallback onSignOut;
  final bool signingOut;
  final Color foregroundColor;
  final VoidCallback? onEditProfile;
  final VoidCallback? onSwitchMode;

  @override
  Widget build(BuildContext context) {
    final auth = AuthService();
    return StreamBuilder<User?>(
      stream: auth.userChanges,
      initialData: auth.currentUser,
      builder: (context, snapshot) {
        final user = snapshot.data;
        final name = user?.displayName?.trim();
        final email = user?.email?.trim() ?? '';
        final title = name == null || name.isEmpty ? email : name;

        return Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: foregroundColor.withValues(alpha: 0.16),
              child: user?.photoURL == null
                  ? Icon(Icons.person, color: foregroundColor, size: 20)
                  : ClipOval(
                      child: Image.network(
                        user!.photoURL!,
                        width: 36,
                        height: 36,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.person,
                          color: foregroundColor,
                          size: 20,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title.isEmpty ? 'Usuario TutorUP' : title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (name != null && name.isNotEmpty && email.isNotEmpty)
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foregroundColor.withValues(alpha: 0.75),
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            if (onEditProfile != null)
              IconButton(
                tooltip: 'Editar perfil',
                onPressed: onEditProfile,
                icon: Icon(Icons.edit_outlined, color: foregroundColor),
              ),
            if (onSwitchMode != null)
              IconButton(
                tooltip: 'Cambiar modo',
                onPressed: onSwitchMode,
                icon: Icon(Icons.swap_horiz_rounded, color: foregroundColor),
              ),
            IconButton(
              tooltip: 'Cerrar sesión',
              onPressed: signingOut ? null : onSignOut,
              icon: signingOut
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: foregroundColor,
                      ),
                    )
                  : Icon(Icons.logout, color: foregroundColor),
            ),
          ],
        );
      },
    );
  }
}
