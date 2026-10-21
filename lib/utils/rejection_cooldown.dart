
class RejectionCooldown {
  RejectionCooldown._();

  // Durée d'attente après le refus d'une demande.
  static const Duration duration = Duration(hours: 24);

  /// Retourne le nombre de secondes restantes.
  /// Retourne 0 si aucun délai n'est applicable ou s'il est terminé.
  static int remainingSeconds(DateTime? rejectedAt) {
    if (rejectedAt == null) return 0;

    final deadline = rejectedAt.add(duration);
    final remaining = deadline.difference(DateTime.now()).inSeconds;

    return remaining > 0 ? remaining : 0;
  }

  /// Affiche le temps restant au format :
  /// 01 j 02 h 03 min 04 s
  static String formatCountdown(int seconds) {
    final safeSeconds = seconds < 0 ? 0 : seconds;

    final days = safeSeconds ~/ 86400;
    final remainingAfterDays = safeSeconds % 86400;

    final hours = remainingAfterDays ~/ 3600;
    final remainingAfterHours = remainingAfterDays % 3600;

    final minutes = remainingAfterHours ~/ 60;
    final remainingSeconds = remainingAfterHours % 60;

    return '${days.toString().padLeft(2, '0')} j '
        '${hours.toString().padLeft(2, '0')} h '
        '${minutes.toString().padLeft(2, '0')} min '
        '${remainingSeconds.toString().padLeft(2, '0')} s';
  }
}
