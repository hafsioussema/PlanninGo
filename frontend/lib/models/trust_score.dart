import 'package:flutter/material.dart';

class TrustScoreFactors {
  final double eventSuccessRate;
  final double participationRate;
  final int reportCount;
  final int positiveReviews;
  final int eventCount;

  TrustScoreFactors({
    this.eventSuccessRate = 0,
    this.participationRate = 0,
    this.reportCount = 0,
    this.positiveReviews = 0,
    this.eventCount = 0,
  });

  factory TrustScoreFactors.fromJson(Map<String, dynamic> json) {
    return TrustScoreFactors(
      eventSuccessRate: json['eventSuccessRate']?.toDouble() ?? 0,
      participationRate: json['participationRate']?.toDouble() ?? 0,
      reportCount: json['reportCount'] ?? 0,
      positiveReviews: json['positiveReviews'] ?? 0,
      eventCount: json['eventCount'] ?? 0,
    );
  }
}

class TrustScore {
  final double value;
  final DateTime lastUpdated;
  final TrustScoreFactors factors;

  TrustScore({
    required this.value,
    required this.lastUpdated,
    required this.factors,
  });

  factory TrustScore.fromJson(Map<String, dynamic> json) {
    return TrustScore(
      value: json['value']?.toDouble() ?? 50,
      lastUpdated: DateTime.parse(json['lastUpdated']),
      factors: TrustScoreFactors.fromJson(json['factors'] ?? {}),
    );
  }

  String get scoreLevel {
    if (value >= 80) return 'Excellent';
    if (value >= 60) return 'Bon';
    if (value >= 40) return 'Moyen';
    if (value >= 20) return 'Faible';
    return 'Très faible';
  }

  Color get scoreColor {
    if (value >= 80) return Colors.green;
    if (value >= 60) return Colors.lightGreen;
    if (value >= 40) return Colors.orange;
    if (value >= 20) return Colors.deepOrange;
    return Colors.red;
  }
}
