import 'package:flutter/material.dart';

class TrustScoreHelpScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Comment améliorer votre score de confiance'),
        backgroundColor: Color(0xFF123B5C),
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF123B5C), Color(0xFF0F9D8A), Color(0xFF65DCC8)],
          ),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🎯 Votre Score de Confiance',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Le score de confiance (0-100) détermine vos permissions dans l\'application :',
                        style: TextStyle(fontSize: 16),
                      ),
                      SizedBox(height: 20),
                      _buildScoreLevel('Faible (0-39)', '1 événement/semaine', Colors.red),
                      _buildScoreLevel('Moyen (40-59)', '3 événements/semaine', Colors.orange),
                      _buildScoreLevel('Bon (60-79)', '5 événements/semaine', Colors.yellow),
                      _buildScoreLevel('Excellent (80-100)', '10 événements/semaine', Colors.green),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📈 Comment améliorer votre score',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildTip(
                        '🎉 Créer des événements réussis',
                        'Organisez des événements qui attirent des participants. Plus vos événements ont de succès, plus votre score augmente.',
                        Icons.event,
                      ),
                      _buildTip(
                        '👥 Participer aux événements',
                        'Rejoignez et participez activement aux événements d\'autres utilisateurs. Votre taux de participation influence votre score.',
                        Icons.people,
                      ),
                      _buildTip(
                        '⭐ Recevoir des avis positifs',
                        'Encouragez les participants à laisser des avis positifs après vos événements. Les avis positifs boostent votre score.',
                        Icons.star,
                      ),
                      _buildTip(
                        '🚫 Éviter les signalements',
                        'Respectez les règles de la communauté. Chaque signalement approuvé par un admin réduit votre score.',
                        Icons.warning,
                      ),
                      _buildTip(
                        '⏰ Être patient',
                        'Votre score s\'améliore progressivement avec le temps et vos actions positives.',
                        Icons.schedule,
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '💡 Conseils pratiques',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildAdvice(
                        'Planifiez vos événements à l\'avance',
                        'Donnez aux participants le temps de s\'organiser.',
                      ),
                      _buildAdvice(
                        'Soyez descriptif',
                        'Une description claire et détaillée attire plus de participants.',
                      ),
                      _buildAdvice(
                        'Choisissez des lieux accessibles',
                        'Facilitez la participation en choisissant des endroits bien desservis.',
                      ),
                      _buildAdvice(
                        'Interagissez avec les participants',
                        'Répondez aux questions et maintenez l\'engagement.',
                      ),
                      _buildAdvice(
                        'Respectez vos engagements',
                        'Ne créez pas d\'événements que vous ne pouvez pas organiser.',
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
              Card(
                elevation: 8,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '🔄 Limites hebdomadaires',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Les limites se réinitialisent chaque semaine (lundi). Si vous avez atteint votre limite :',
                        style: TextStyle(fontSize: 16),
                      ),
                      SizedBox(height: 16),
                      _buildOption(
                        '⏳ Attendre la semaine suivante',
                        'Votre quota se renouvelle automatiquement.',
                      ),
                      _buildOption(
                        '📈 Améliorer votre score',
                        'Un score plus élevé = plus d\'événements autorisés.',
                      ),
                      _buildOption(
                        '📋 Demande d\'approbation',
                        'Pour les scores < 30, vous pouvez demander l\'approbation d\'un admin.',
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreLevel(String level, String limit, Color color) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  level,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  limit,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTip(String title, String description, IconData icon) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFF0F9D8A).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: Color(0xFF0F9D8A),
              size: 24,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvice(String title, String description) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle,
            color: Colors.green,
            size: 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOption(String title, String description) {
    return Container(
      margin: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.arrow_forward,
            color: Color(0xFF0F9D8A),
            size: 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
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