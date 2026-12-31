class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.vehicleModel,
    required this.region,
    this.phone = '',
    this.address = '',
    this.preferredLanguage = 'English',
    this.photoAvatar = 'initials',
    this.notifRecalls = true,
    this.notifMilestones = true,
    this.notifTips = true,
    this.notifRegulations = true,
    this.createdAt = '',
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String vehicleModel;
  final String region;
  final String phone;
  final String address;
  final String preferredLanguage;
  final String photoAvatar;
  final bool notifRecalls;
  final bool notifMilestones;
  final bool notifTips;
  final bool notifRegulations;
  final String createdAt;

  bool get isAdmin => role == 'admin';
  bool get isGuest => role == 'guest';

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'parent',
        vehicleModel: (json['vehicle_model'] as String?) ?? '',
        region: (json['region'] as String?) ?? 'United States',
        phone: (json['phone'] as String?) ?? '',
        address: (json['address'] as String?) ?? '',
        preferredLanguage: (json['preferred_language'] as String?) ?? 'English',
        photoAvatar: (json['photo_avatar'] as String?) ?? 'initials',
        notifRecalls: json['notif_recalls'] == null ? true : (json['notif_recalls'] == true || json['notif_recalls'] == 1),
        notifMilestones: json['notif_milestones'] == null ? true : (json['notif_milestones'] == true || json['notif_milestones'] == 1),
        notifTips: json['notif_tips'] == null ? true : (json['notif_tips'] == true || json['notif_tips'] == 1),
        notifRegulations: json['notif_regulations'] == null ? true : (json['notif_regulations'] == true || json['notif_regulations'] == 1),
        createdAt: (json['created_at'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'vehicle_model': vehicleModel,
        'region': region,
        'phone': phone,
        'address': address,
        'preferred_language': preferredLanguage,
        'photo_avatar': photoAvatar,
        'notif_recalls': notifRecalls,
        'notif_milestones': notifMilestones,
        'notif_tips': notifTips,
        'notif_regulations': notifRegulations,
        'created_at': createdAt,
      };
}

class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.ageMonths,
    required this.weightKg,
    required this.heightCm,
    required this.vehicleModel,
    required this.hasIsofix,
    required this.seatPosition,
    required this.recommendedStage,
    this.notes = '',
  });

  final int id;
  final String name;
  final int ageMonths;
  final double weightKg;
  final double heightCm;
  final String vehicleModel;
  final bool hasIsofix;
  final String seatPosition;
  final String recommendedStage;
  final String notes;

  String get ageLabel {
    if (ageMonths < 12) return '$ageMonths mo';
    final years = ageMonths ~/ 12;
    final rem = ageMonths % 12;
    return rem == 0 ? '$years yr' : '$years yr $rem mo';
  }

  factory ChildProfile.fromJson(Map<String, dynamic> json) => ChildProfile(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: (json['name'] as String?) ?? '',
        ageMonths: (json['age_months'] as num?)?.toInt() ?? 0,
        weightKg: (json['weight_kg'] as num?)?.toDouble() ?? 0,
        heightCm: (json['height_cm'] as num?)?.toDouble() ?? 0,
        vehicleModel: (json['vehicle_model'] as String?) ?? '',
        hasIsofix: json['has_isofix'] == true || json['has_isofix'] == 1,
        seatPosition: (json['seat_position'] as String?) ?? 'Rear Center',
        recommendedStage: (json['recommended_stage'] as String?) ?? 'Convertible (Rear/Forward)',
        notes: (json['notes'] as String?) ?? '',
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'age_months': ageMonths,
        'weight_kg': weightKg,
        'height_cm': heightCm,
        'vehicle_model': vehicleModel,
        'has_isofix': hasIsofix,
        'seat_position': seatPosition,
        'recommended_stage': recommendedStage,
        'notes': notes,
      };
}

class CarSeat {
  const CarSeat({
    required this.id,
    required this.brand,
    required this.model,
    required this.stage,
    required this.minAgeMonths,
    required this.maxAgeMonths,
    required this.minWeightKg,
    required this.maxWeightKg,
    required this.minHeightCm,
    required this.maxHeightCm,
    required this.isofixCompatible,
    required this.certification,
    required this.safetyRating,
    required this.priceUsd,
    required this.keyFeatures,
    required this.summary,
    this.matchScore,
  });

  final int id;
  final String brand;
  final String model;
  final String stage;
  final int minAgeMonths;
  final int maxAgeMonths;
  final double minWeightKg;
  final double maxWeightKg;
  final double minHeightCm;
  final double maxHeightCm;
  final bool isofixCompatible;
  final String certification;
  final double safetyRating;
  final int priceUsd;
  final List<String> keyFeatures;
  final String summary;
  final int? matchScore;

  String get fullName => '$brand $model';

  factory CarSeat.fromJson(Map<String, dynamic> json) => CarSeat(
        id: (json['id'] as num?)?.toInt() ?? 0,
        brand: (json['brand'] as String?) ?? '',
        model: (json['model'] as String?) ?? '',
        stage: (json['stage'] as String?) ?? '',
        minAgeMonths: (json['min_age_months'] as num?)?.toInt() ?? 0,
        maxAgeMonths: (json['max_age_months'] as num?)?.toInt() ?? 120,
        minWeightKg: (json['min_weight_kg'] as num?)?.toDouble() ?? 0,
        maxWeightKg: (json['max_weight_kg'] as num?)?.toDouble() ?? 45,
        minHeightCm: (json['min_height_cm'] as num?)?.toDouble() ?? 40,
        maxHeightCm: (json['max_height_cm'] as num?)?.toDouble() ?? 150,
        isofixCompatible: json['isofix_compatible'] == true || json['isofix_compatible'] == 1,
        certification: (json['certification'] as String?) ?? '',
        safetyRating: (json['safety_rating'] as num?)?.toDouble() ?? 4.5,
        priceUsd: (json['price_usd'] as num?)?.toInt() ?? 0,
        keyFeatures: ((json['key_features'] as List?) ?? const []).map((e) => e.toString()).toList(),
        summary: (json['summary'] as String?) ?? '',
        matchScore: (json['match_score'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'brand': brand,
        'model': model,
        'stage': stage,
        'min_age_months': minAgeMonths,
        'max_age_months': maxAgeMonths,
        'min_weight_kg': minWeightKg,
        'max_weight_kg': maxWeightKg,
        'min_height_cm': minHeightCm,
        'max_height_cm': maxHeightCm,
        'isofix_compatible': isofixCompatible,
        'certification': certification,
        'safety_rating': safetyRating,
        'price_usd': priceUsd,
        'key_features': keyFeatures,
        'summary': summary,
        if (matchScore != null) 'match_score': matchScore,
      };
}

class RecommendationResult {
  const RecommendationResult({
    required this.childName,
    required this.recommendedStage,
    required this.rationale,
    required this.seats,
  });

  final String childName;
  final String recommendedStage;
  final String rationale;
  final List<CarSeat> seats;
}

class RecommendationHistoryItem {
  const RecommendationHistoryItem({
    required this.id,
    required this.childName,
    required this.recommendedStage,
    required this.rationale,
    required this.createdAt,
  });

  final int id;
  final String childName;
  final String recommendedStage;
  final String rationale;
  final String createdAt;

  factory RecommendationHistoryItem.fromJson(Map<String, dynamic> json) => RecommendationHistoryItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        childName: (json['child_name'] as String?) ?? 'Child',
        recommendedStage: (json['recommended_stage'] as String?) ?? '',
        rationale: (json['rationale'] as String?) ?? '',
        createdAt: (json['created_at'] as String?) ?? '',
      );
}

class InstallGuide {
  const InstallGuide({
    required this.id,
    required this.title,
    required this.stage,
    required this.method,
    required this.durationMinutes,
    required this.difficulty,
    required this.summary,
    required this.steps,
    required this.warnings,
    required this.completedSteps,
  });

  final int id;
  final String title;
  final String stage;
  final String method;
  final int durationMinutes;
  final String difficulty;
  final String summary;
  final List<String> steps;
  final List<String> warnings;
  final List<int> completedSteps;

  double get progress => steps.isEmpty ? 0 : completedSteps.length / steps.length;

  InstallGuide copyWith({List<int>? completedSteps}) => InstallGuide(
        id: id,
        title: title,
        stage: stage,
        method: method,
        durationMinutes: durationMinutes,
        difficulty: difficulty,
        summary: summary,
        steps: steps,
        warnings: warnings,
        completedSteps: completedSteps ?? this.completedSteps,
      );

  factory InstallGuide.fromJson(Map<String, dynamic> json) => InstallGuide(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: (json['title'] as String?) ?? '',
        stage: (json['stage'] as String?) ?? '',
        method: (json['method'] as String?) ?? '',
        durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 5,
        difficulty: (json['difficulty'] as String?) ?? 'Easy',
        summary: (json['summary'] as String?) ?? '',
        steps: ((json['steps'] as List?) ?? const []).map((e) => e.toString()).toList(),
        warnings: ((json['warnings'] as List?) ?? const []).map((e) => e.toString()).toList(),
        completedSteps: ((json['completed_steps'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(),
      );
}

class SafetyRegulation {
  const SafetyRegulation({
    required this.id,
    required this.region,
    required this.standardCode,
    required this.title,
    required this.stageRule,
    required this.summary,
    required this.rearFacingMin,
    required this.boosterRule,
    required this.effectiveDate,
    required this.officialSource,
  });

  final int id;
  final String region;
  final String standardCode;
  final String title;
  final String stageRule;
  final String summary;
  final String rearFacingMin;
  final String boosterRule;
  final String effectiveDate;
  final String officialSource;

  factory SafetyRegulation.fromJson(Map<String, dynamic> json) => SafetyRegulation(
        id: (json['id'] as num?)?.toInt() ?? 0,
        region: (json['region'] as String?) ?? '',
        standardCode: (json['standard_code'] as String?) ?? '',
        title: (json['title'] as String?) ?? '',
        stageRule: (json['stage_rule'] as String?) ?? '',
        summary: (json['summary'] as String?) ?? '',
        rearFacingMin: (json['rear_facing_min'] as String?) ?? '',
        boosterRule: (json['booster_rule'] as String?) ?? '',
        effectiveDate: (json['effective_date'] as String?) ?? '',
        officialSource: (json['official_source'] as String?) ?? '',
      );
}

class SafetyNotification {
  const SafetyNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.severity,
    required this.isRead,
    required this.createdAt,
  });

  final int id;
  final String title;
  final String body;
  final String category;
  final String severity;
  final bool isRead;
  final String createdAt;

  SafetyNotification copyWith({bool? isRead}) => SafetyNotification(
        id: id,
        title: title,
        body: body,
        category: category,
        severity: severity,
        isRead: isRead ?? this.isRead,
        createdAt: createdAt,
      );

  factory SafetyNotification.fromJson(Map<String, dynamic> json) => SafetyNotification(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: (json['title'] as String?) ?? '',
        body: (json['body'] as String?) ?? '',
        category: (json['category'] as String?) ?? 'Info',
        severity: (json['severity'] as String?) ?? 'info',
        isRead: json['is_read'] == true || json['is_read'] == 1,
        createdAt: (json['created_at'] as String?) ?? '',
      );
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.content,
    required this.topic,
    required this.createdAt,
  });

  final int id;
  final String sender;
  final String content;
  final String topic;
  final String createdAt;

  bool get isUser => sender == 'user';

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: (json['id'] as num?)?.toInt() ?? 0,
        sender: (json['sender'] as String?) ?? 'assistant',
        content: (json['content'] as String?) ?? '',
        topic: (json['topic'] as String?) ?? 'general',
        createdAt: (json['created_at'] as String?) ?? '',
      );
}

class AdminOverview {
  const AdminOverview({
    required this.metrics,
    required this.seatStages,
  });

  final Map<String, int> metrics;
  final Map<String, int> seatStages;

  factory AdminOverview.fromJson(Map<String, dynamic> json) {
    final m = (json['metrics'] as Map?) ?? const {};
    final s = (json['seat_stages'] as Map?) ?? const {};
    return AdminOverview(
      metrics: m.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
      seatStages: s.map((k, v) => MapEntry(k.toString(), (v as num).toInt())),
    );
  }
}
