import 'package:flutter/material.dart';

class AdminApprovalGuideScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Guide d\'Approbation Admin'),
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
                        '🎯 Système de Demandes d\'Approbation',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Les utilisateurs avec un score de confiance < 30 ne peuvent pas créer d\'événements directement. Ils doivent envoyer une demande d\'approbation.',
                        style: TextStyle(fontSize: 16),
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
                        '📋 Comment Accéder aux Demandes',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildStep(
                        '1',
                        'Aller dans l\'écran Admin',
                        'Accédez au tableau de bord administrateur',
                        Icons.admin_panel_settings,
                      ),
                      _buildStep(
                        '2',
                        'Cliquer sur "Approvals"',
                        'Ouvrez la section des demandes d\'approbation',
                        Icons.pending_actions,
                      ),
                      _buildStep(
                        '3',
                        'Voir la liste des demandes',
                        'Toutes les demandes en attente s\'affichent',
                        Icons.list,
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
                        '✅ Comment Approuver une Demande',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildStep(
                        '1',
                        'Examiner les détails',
                        'Lisez le titre, la description, la date et les informations du créateur',
                        Icons.visibility,
                      ),
                      _buildStep(
                        '2',
                        'Cliquer sur "Approuver"',
                        'Le bouton vert avec l\'icône de validation',
                        Icons.check_circle,
                      ),
                      _buildStep(
                        '3',
                        'Ajouter une raison (optionnel)',
                        'Expliquez pourquoi vous approuvez (ex: "Événement bien organisé")',
                        Icons.edit_note,
                      ),
                      _buildStep(
                        '4',
                        'Confirmer l\'approbation',
                        'L\'événement sera automatiquement créé et publié',
                        Icons.publish,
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
                        '❌ Comment Rejeter une Demande',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildStep(
                        '1',
                        'Identifier les problèmes',
                        'Vérifiez si l\'événement respecte les règles',
                        Icons.warning,
                      ),
                      _buildStep(
                        '2',
                        'Cliquer sur "Rejeter"',
                        'Le bouton rouge avec l\'icône d\'annulation',
                        Icons.cancel,
                      ),
                      _buildStep(
                        '3',
                        'Expliquer la raison',
                        'Donnez une raison claire pour le rejet (obligatoire)',
                        Icons.feedback,
                      ),
                      _buildStep(
                        '4',
                        'Confirmer le rejet',
                        'L\'utilisateur sera notifié de la décision',
                        Icons.notification_important,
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
                        '🔍 Critères d\'Évaluation',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildCriterion(
                        '✅ Approuver si :',
                        [
                          'L\'événement respecte les règles de la communauté',
                          'Les informations sont complètes et claires',
                          'Le créateur semble fiable',
                          'L\'événement a un intérêt pour la communauté',
                          'La date et le lieu sont appropriés',
                        ],
                        Colors.green,
                      ),
                      SizedBox(height: 16),
                      _buildCriterion(
                        '❌ Rejeter si :',
                        [
                          'L\'événement contient du contenu inapproprié',
                          'Les informations sont incomplètes ou vagues',
                          'Le créateur a un historique problématique',
                          'L\'événement semble être du spam',
                          'La date ou le lieu sont problématiques',
                        ],
                        Colors.red,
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
                        '💡 Conseils pour les Admins',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF123B5C),
                        ),
                      ),
                      SizedBox(height: 16),
                      _buildTip(
                        'Soyez cohérent',
                        'Appliquez les mêmes critères pour tous les utilisateurs',
                        Icons.balance,
                      ),
                      _buildTip(
                        'Répondez rapidement',
                        'Les utilisateurs attendent une réponse dans les 24-48h',
                        Icons.schedule,
                      ),
                      _buildTip(
                        'Donnez des raisons constructives',
                        'Aidez les utilisateurs à comprendre et s\'améliorer',
                        Icons.lightbulb,
                      ),
                      _buildTip(
                        'Surveillez les patterns',
                        'Identifiez les créateurs qui ont besoin d\'aide',
                        Icons.trending_up,
                      ),
                      _buildTip(
                        'Utilisez votre jugement',
                        'Chaque cas est unique, adaptez votre évaluation',
                        Icons.psychology,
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

  Widget _buildStep(String number, String title, String description, IconData icon) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Color(0xFF0F9D8A),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: Color(0xFF0F9D8A), size: 20),
                    SizedBox(width: 8),
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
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

  Widget _buildCriterion(String title, List<String> items, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: color,
          ),
        ),
        SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.fiber_manual_record,
                size: 8,
                color: color,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
        )),
      ],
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
} 