import 'package:flutter/material.dart';
import '../models/trust_score.dart';
import '../services/trust_score_service.dart';

class TrustScoreWidget extends StatelessWidget {
  final String userId;

  const TrustScoreWidget({Key? key, required this.userId}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: TrustScoreService.getTrustScore(userId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Erreur: ${snapshot.error}',
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: Text('Aucune donnée disponible'),
          );
        }

        final data = snapshot.data!;
        // backend renvoie { success, data: { trustScore: { ... } } }
        final trustScoreData = (data['data'] != null ? data['data']['trustScore'] : data['trustScore']) ?? {};
        
        // Créer un objet TrustScore à partir des données
        final trustScore = TrustScore(
          value: (trustScoreData['value'] ?? 0).toDouble(),
          lastUpdated: DateTime.tryParse(trustScoreData['lastUpdated'] ?? '') ?? DateTime.now(),
          factors: TrustScoreFactors(
            eventCount: trustScoreData['factors']?['eventCount'] ?? 0,
            positiveReviews: trustScoreData['factors']?['positiveReviews'] ?? 0,
            eventSuccessRate: (trustScoreData['factors']?['eventSuccessRate'] ?? 0).toDouble(),
            reportCount: trustScoreData['factors']?['reportCount'] ?? 0,
          ),
        );

        return Card(
          elevation: 4,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_user, size: 24),
                    const SizedBox(width: 8),
                    Text(
                      'Score de confiance',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: trustScore.value / 100,
                          strokeWidth: 10,
                          backgroundColor: Colors.grey[300],
                          valueColor: AlwaysStoppedAnimation<Color>(
                            trustScore.scoreColor,
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${trustScore.value.round()}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            trustScore.scoreLevel,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildStatItem(
                  context,
                  'Événements créés',
                  trustScore.factors.eventCount.toString(),
                  Icons.event,
                ),
                _buildStatItem(
                  context,
                  'Avis positifs',
                  trustScore.factors.positiveReviews.toString(),
                  Icons.thumb_up,
                ),
                _buildStatItem(
                  context,
                  'Taux de succès',
                  '${(trustScore.factors.eventSuccessRate * 100).round()}%',
                  Icons.check_circle,
                ),
                if (trustScore.factors.reportCount > 0)
                  _buildStatItem(
                    context,
                    'Signalements',
                    trustScore.factors.reportCount.toString(),
                    Icons.warning,
                    color: Colors.red,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String label,
    String value,
    IconData icon, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
          ),
        ],
      ),
    );
  }
}
