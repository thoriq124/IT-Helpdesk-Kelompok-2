import 'package:flutter/material.dart';
import '../config/api_config.dart';
import '../core/app_theme.dart';
import '../models/models.dart';

class UserAvatarCircle extends StatelessWidget {
  final String? avatarUrl;
  final String? token;
  final String initials;
  final double size;
  final List<Color> gradientColors;

  const UserAvatarCircle({
    super.key,
    this.avatarUrl,
    this.token,
    required this.initials,
    this.size = 44,
    this.gradientColors = const [
      AppColors.gradientStart,
      AppColors.gradientEnd,
    ],
  });

  @override
  Widget build(BuildContext context) {
    final fullUrl = ApiConfig.protectedImageUrl(avatarUrl, token);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: fullUrl != null
          ? Image.network(
              fullUrl,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _initialsText(),
            )
          : _initialsText(),
    );
  }

  Widget _initialsText() => Text(
    initials,
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w600,
      fontSize: size * 0.34,
    ),
  );
}

class DashboardHeader extends StatelessWidget {
  final AppUser user;
  final String? token;
  final String subtitle;
  final bool uppercaseSubtitle;
  final int unreadCount;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationTap;

  const DashboardHeader({
    super.key,
    required this.user,
    required this.token,
    required this.subtitle,
    this.uppercaseSubtitle = false,
    required this.unreadCount,
    required this.onProfileTap,
    required this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onProfileTap,
          child: UserAvatarCircle(
            avatarUrl: user.avatarUrl,
            token: token,
            initials: user.initials,
            size: 44,
            gradientColors: user.role == 'admin'
                ? const [Color(0xFF142C51), AppColors.gradientStart]
                : user.role == 'teknisi'
                ? const [AppColors.blueInk, AppColors.gradientStart]
                : const [AppColors.gradientStart, AppColors.gradientEnd],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${user.name}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                  height: 1.3,
                ),
              ),
              Text(
                uppercaseSubtitle ? subtitle.toUpperCase() : subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: uppercaseSubtitle ? 11 : 12,
                  fontWeight: uppercaseSubtitle
                      ? FontWeight.w600
                      : FontWeight.w400,
                  letterSpacing: uppercaseSubtitle ? 0.6 : 0,
                  color: uppercaseSubtitle
                      ? AppColors.blueInk
                      : AppColors.slate,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onNotificationTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0D182334),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  size: 21,
                  color: AppColors.ink,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 9,
                    top: 9,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: AppColors.gradientStart,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class WelcomeBanner extends StatelessWidget {
  final IconData roleIcon;
  final String title;
  final String description;
  final String ctaLabel;
  final IconData ctaIcon;
  final VoidCallback onCtaTap;

  const WelcomeBanner({
    super.key,
    required this.roleIcon,
    required this.title,
    required this.description,
    required this.ctaLabel,
    required this.ctaIcon,
    required this.onCtaTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 138),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Top-right transparent circle (12%)
          Positioned(
            right: -26,
            top: -28,
            child: Container(
              width: 116,
              height: 116,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          // Bottom-left curved arc (10%)
          Positioned(
            left: -34,
            bottom: -42,
            child: Container(
              width: 108,
              height: 108,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 14,
                ),
              ),
            ),
          ),
          // Crisp small role icon without extra circle
          Positioned(
            right: 18,
            top: 18,
            child: Icon(
              roleIcon,
              size: 26,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 36),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        description,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.94),
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    onTap: onCtaTap,
                    borderRadius: BorderRadius.circular(12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(ctaIcon, size: 17, color: AppColors.blueInk),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              ctaLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.blueInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum SummaryTone { total, waiting, progress, done }

class SummaryCardSpec {
  final String id;
  final String label;
  final int count;
  final IconData icon;
  final SummaryTone tone;

  const SummaryCardSpec({
    required this.id,
    required this.label,
    required this.count,
    required this.icon,
    required this.tone,
  });
}

class SummaryGrid extends StatelessWidget {
  final String title;
  final List<SummaryCardSpec> items;
  final String activeId;
  final ValueChanged<String> onSelect;

  const SummaryGrid({
    super.key,
    required this.title,
    required this.items,
    required this.activeId,
    required this.onSelect,
  });

  Color _inactiveNumberColor(SummaryTone tone) {
    switch (tone) {
      case SummaryTone.done:
        return AppColors.greenText;
      case SummaryTone.waiting:
        return AppColors.amberText;
      case SummaryTone.total:
      case SummaryTone.progress:
        return AppColors.blueInk;
    }
  }

  Color _iconColor(SummaryTone tone) {
    switch (tone) {
      case SummaryTone.done:
        return AppColors.greenText;
      case SummaryTone.waiting:
        return AppColors.amberText;
      case SummaryTone.total:
      case SummaryTone.progress:
        return AppColors.blueInk;
    }
  }

  Color _inactiveIconBg(SummaryTone tone) {
    switch (tone) {
      case SummaryTone.done:
        return AppColors.greenBg;
      case SummaryTone.waiting:
        return AppColors.amberBg;
      case SummaryTone.progress:
        return const Color(0xFFDCEBFC);
      case SummaryTone.total:
        return Colors.white.withValues(alpha: 0.9);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 74,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            final active = item.id == activeId;
            return GestureDetector(
              onTap: () => onSelect(item.id),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: active ? AppColors.primaryGradient : null,
                  color: active ? null : AppColors.lightBlueCard,
                  borderRadius: BorderRadius.circular(16),
                  border: active
                      ? null
                      : Border.all(color: AppColors.lightBlueBorder),
                  boxShadow: active
                      ? const [
                          BoxShadow(
                            color: Color(0x1F0B3159),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.count.toString().padLeft(2, '0'),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w600,
                            height: 1.15,
                            color: active
                                ? AppColors.inkDark
                                : _inactiveNumberColor(item.tone),
                          ),
                        ),
                        Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: active
                                ? Colors.white.withValues(alpha: 0.92)
                                : _inactiveIconBg(item.tone),
                          ),
                          child: Icon(
                            item.icon,
                            size: 14,
                            color: _iconColor(item.tone),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: active ? AppColors.inkDark : AppColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class StatusBadge extends StatelessWidget {
  final String label;

  const StatusBadge({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    Color bg = AppColors.amberBg;
    Color fg = AppColors.amberText;

    if (label == 'Selesai' ||
        label == 'Disetujui' ||
        label == 'Terverifikasi' ||
        label == 'Aktif') {
      bg = AppColors.greenBg;
      fg = AppColors.greenText;
    } else if (label == 'Diproses' ||
        label == 'Ditangani' ||
        label == 'Dikonfirmasi') {
      bg = AppColors.blueBg;
      fg = AppColors.blueText;
    } else if (label == 'Ditolak') {
      bg = AppColors.redBg;
      fg = AppColors.redText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class TicketListCard extends StatelessWidget {
  final TicketItem ticket;
  final String statusLabel;
  final String? subtitle;
  final String meta;
  final VoidCallback onTap;

  const TicketListCard({
    super.key,
    required this.ticket,
    required this.statusLabel,
    this.subtitle,
    required this.meta,
    required this.onTap,
  });

  IconData _categoryIcon(String key) {
    switch (key) {
      case 'printer':
        return Icons.print_outlined;
      case 'wifi':
        return Icons.wifi_rounded;
      case 'app':
        return Icons.web_asset_rounded;
      case 'mail':
        return Icons.mail_outline_rounded;
      default:
        return Icons.laptop_mac_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F182334),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.lightBlueCard,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                _categoryIcon(ticket.categoryIcon),
                size: 19,
                color: AppColors.blueInk,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        ticket.ticketNumber,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.blueInk,
                        ),
                      ),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: StatusBadge(label: statusLabel),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ticket.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.slate,
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.slate,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

class ServerErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ServerErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.redBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 18, color: AppColors.redText),
              SizedBox(width: 8),
              Text(
                'Gagal Terhubung ke Server',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.redText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Coba Lagi', style: TextStyle(fontSize: 12.5)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.redText,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PrimaryGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final double height;
  final double borderRadius;

  const PrimaryGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.height = 50,
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    return GestureDetector(
      onTap: disabled ? null : onPressed,
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: disabled ? null : AppColors.primaryGradient,
          color: disabled ? const Color(0xFFE2E8F0) : null,
          borderRadius: BorderRadius.circular(borderRadius),
          boxShadow: disabled
              ? null
              : const [
                  BoxShadow(
                    color: Color(0x1F0B3159),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.3,
                  color: AppColors.inkDark,
                ),
              )
            : Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: disabled ? const Color(0xFF94A3B8) : AppColors.inkDark,
                ),
              ),
      ),
    );
  }
}
