import 'package:flutter/material.dart';
import '../providers/ecosystem_state.dart';

class WeaponThumbnail extends StatelessWidget {
  final Map<String, dynamic> weapon;
  final EcosystemState state;
  final double size;

  const WeaponThumbnail({
    super.key,
    required this.weapon,
    required this.state,
    this.size = 60,
  });

  @override
  Widget build(BuildContext context) {
    final assetImg = weapon['asset_img']?.toString();
    final webImg = weapon['web_img']?.toString();

    if (assetImg != null && assetImg.isNotEmpty) {
      return Image.asset(
        assetImg,
        fit: BoxFit.contain,
        errorBuilder: (ctx, err, stack) => _buildFallbackIcon(size * 0.5),
      );
    } else if (webImg != null && webImg.isNotEmpty) {
      return Image.network(
        webImg,
        fit: BoxFit.contain,
        loadingBuilder: (ctx, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: state.primaryAccent,
              ),
            ),
          );
        },
        errorBuilder: (ctx, err, stack) => _buildFallbackIcon(size * 0.5),
      );
    }
    return _buildFallbackIcon(size * 0.5);
  }

  Widget _buildFallbackIcon(double iconSize) {
    final String tipo = (weapon['tipo'] ?? '').toString().toLowerCase();
    IconData icon = Icons.shield_outlined;
    if (tipo.contains('katana') || tipo.contains('espada') || tipo.contains('colosal')) {
      icon = Icons.hardware;
    } else if (tipo.contains('baston') || tipo.contains('hechizo')) {
      icon = Icons.auto_fix_high;
    } else if (tipo.contains('alabarda') || tipo.contains('lanza')) {
      icon = Icons.architecture;
    } else if (tipo.contains('arco')) {
      icon = Icons.adjust;
    }
    return Center(
      child: Icon(icon, color: state.primaryAccent, size: iconSize),
    );
  }
}
