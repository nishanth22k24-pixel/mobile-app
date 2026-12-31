import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/seatright_models.dart';
import '../services/seatright_api.dart';

class SeatRightController extends ChangeNotifier {
  SeatRightController({SeatRightApi? api}) : api = api ?? SeatRightApi() {
    _loadSeedDefaults();
  }

  final SeatRightApi api;

  static const _kTokenKey = 'seatright_token';
  static const _kBaseUrlKey = 'seatright_api_url';
  static const _kUserKey = 'seatright_user';
  static const _kChildrenKey = 'seatright_children';
  static const _kGuideProgressKey = 'seatright_guide_progress';
  static const _kThemeModeKey = 'seatright_theme_mode';

  ThemeMode themeMode = ThemeMode.light;
  bool isBackendOnline = false;
  bool isBusy = false;
  String? errorMessage;

  UserProfile? currentUser;
  List<ChildProfile> children = [];
  List<CarSeat> seats = [];
  RecommendationResult? latestRecommendation;
  List<RecommendationHistoryItem> recommendationHistory = [];
  List<InstallGuide> guides = [];
  List<SafetyRegulation> regulations = [];
  List<SafetyNotification> notifications = [];
  List<ChatMessage> chatMessages = [];
  AdminOverview? adminOverview;
  List<UserProfile> adminUsers = [];

  int get unreadNotifications => notifications.where((n) => !n.isRead).length;
  bool get isAuthenticated => currentUser != null;

  void _loadSeedDefaults() {
    seats = const [
      CarSeat(
        id: 1, brand: 'Graco', model: 'SnugRide SnugLock 35', stage: 'Rear-Facing Infant',
        minAgeMonths: 0, maxAgeMonths: 18, minWeightKg: 1.8, maxWeightKg: 15.9,
        minHeightCm: 43, maxHeightCm: 81, isofixCompatible: true, certification: 'FMVSS 213',
        safetyRating: 4.8, priceUsd: 229,
        keyFeatures: ['One-second SnugLock', 'Anti-rebound base', 'No-rethread harness'],
        summary: 'Lightweight infant carrier with effortless click-in base installation for newborns.',
      ),
      CarSeat(
        id: 2, brand: 'Cybex', model: 'Cloud G Lux i-Size', stage: 'Rear-Facing Infant',
        minAgeMonths: 0, maxAgeMonths: 24, minWeightKg: 1.8, maxWeightKg: 15.0,
        minHeightCm: 45, maxHeightCm: 87, isofixCompatible: true, certification: 'UN R129 (i-Size)',
        safetyRating: 4.9, priceUsd: 399,
        keyFeatures: ['Ergonomic near-flat recline', 'Linear side-impact', 'Load leg base'],
        summary: 'Premium i-Size infant seat with advanced side-impact shielding and airflow channels.',
      ),
      CarSeat(
        id: 3, brand: 'Nuna', model: 'Rava Convertible', stage: 'Convertible (Rear/Forward)',
        minAgeMonths: 0, maxAgeMonths: 84, minWeightKg: 2.3, maxWeightKg: 29.5,
        minHeightCm: 45, maxHeightCm: 124, isofixCompatible: true, certification: 'FMVSS 213',
        safetyRating: 4.9, priceUsd: 549,
        keyFeatures: ['Extended rear-facing', 'Simply Secure doors', '10-position recline'],
        summary: 'Extended rear-facing convertible engineered for effortless belt-path installation.',
      ),
      CarSeat(
        id: 4, brand: 'Britax', model: 'One4Life ClickTight', stage: 'Convertible (Rear/Forward)',
        minAgeMonths: 0, maxAgeMonths: 120, minWeightKg: 2.3, maxWeightKg: 54.4,
        minHeightCm: 48, maxHeightCm: 160, isofixCompatible: true, certification: 'FMVSS 213',
        safetyRating: 4.8, priceUsd: 399,
        keyFeatures: ['ClickTight tensioner', 'Steel frame', '10-year lifespan'],
        summary: 'All-in-one seat with rock-solid installation that grows from infant to booster.',
      ),
      CarSeat(
        id: 5, brand: 'Maxi-Cosi', model: 'Pria Max All-in-One', stage: 'Forward-Facing Harness',
        minAgeMonths: 12, maxAgeMonths: 108, minWeightKg: 9.0, maxWeightKg: 45.0,
        minHeightCm: 74, maxHeightCm: 145, isofixCompatible: true, certification: 'FMVSS 213 / CMVSS',
        safetyRating: 4.7, priceUsd: 329,
        keyFeatures: ['Magnetic chest clip', 'Out-of-the-way harness', 'Air Protect'],
        summary: 'Family-friendly harness seat designed to prevent twisted straps and speed buckling.',
      ),
      CarSeat(
        id: 6, brand: 'Chicco', model: 'KidFit Zip Air Plus', stage: 'High-Back Booster',
        minAgeMonths: 48, maxAgeMonths: 144, minWeightKg: 18.1, maxWeightKg: 45.4,
        minHeightCm: 96.5, maxHeightCm: 145, isofixCompatible: true, certification: 'FMVSS 213',
        safetyRating: 4.8, priceUsd: 169,
        keyFeatures: ['SuperCinch LATCH', 'DuoZone side protection', '3D AirMesh'],
        summary: 'Top-rated booster with rigid shoulder belt guides and breathable washable fabrics.',
      ),
      CarSeat(
        id: 7, brand: 'BeSafe', model: 'iZi Flex Fix i-Size', stage: 'High-Back Booster',
        minAgeMonths: 48, maxAgeMonths: 144, minWeightKg: 15.0, maxWeightKg: 36.0,
        minHeightCm: 100, maxHeightCm: 150, isofixCompatible: true, certification: 'UN R129 (i-Size)',
        safetyRating: 4.9, priceUsd: 319,
        keyFeatures: ['PAD+ chest guard', 'Slim side bumpers', 'Lockable ISOfix arms'],
        summary: 'i-Size booster designed for three-across seating and top side-impact protection.',
      ),
      CarSeat(
        id: 8, brand: 'Graco', model: 'TurboBooster LX Backless', stage: 'Backless Booster',
        minAgeMonths: 60, maxAgeMonths: 144, minWeightKg: 18.1, maxWeightKg: 54.4,
        minHeightCm: 109, maxHeightCm: 145, isofixCompatible: true, certification: 'FMVSS 213',
        safetyRating: 4.6, priceUsd: 59,
        keyFeatures: ['Integrated cup holder', 'Front-adjust latch', 'Travel lightweight'],
        summary: 'Compact everyday backless booster for older kids who sit upright consistently.',
      ),
    ];

    guides = const [
      InstallGuide(
        id: 1, title: 'Rear-Facing Infant Base (ISOFIX/LATCH)', stage: 'Rear-Facing Infant',
        method: 'ISOFIX / LATCH', durationMinutes: 8, difficulty: 'Easy',
        summary: 'Install a rear-facing carrier base securely using lower anchors with a verified angle check.',
        steps: [
          'Park on a level surface and check your vehicle manual for lower anchor positions.',
          'Place the base rear-facing on the back seat and extend ISOFIX/LATCH connectors.',
          'Click connectors into the lower anchor bars until indicators turn green.',
          'Apply firm downward pressure while tightening the strap or rigid arms.',
          'Verify recline bubble/line so the infant airway stays open (30–45°).',
          'Run the 1-inch (2.5 cm) tug test at the belt path.',
        ],
        warnings: [
          'Never place a rear-facing seat in front of an active passenger airbag.',
          'Do not combine lower anchors and vehicle belt unless explicitly permitted.',
        ],
        completedSteps: [],
      ),
      InstallGuide(
        id: 2, title: 'Convertible Seat — Extended Rear-Facing', stage: 'Convertible (Rear/Forward)',
        method: 'Seat Belt + Lock-Off', durationMinutes: 12, difficulty: 'Moderate',
        summary: 'Secure a convertible seat rear-facing using the vehicle lap-shoulder belt.',
        steps: [
          'Set the recline foot to the rear-facing position marked for your child weight.',
          'Route the vehicle belt cleanly through the blue-coded rear-facing path.',
          'Buckle the belt and press down firmly in the center of the seat shell.',
          'Pull the shoulder belt fully out to lock the retractor or close the lock-off.',
          'Tighten slack until movement at the belt path is strictly under 1 inch.',
          'Verify harness straps sit at or BELOW shoulders and pass the pinch test.',
        ],
        warnings: [
          'Avoid bulky winter coats underneath the harness straps.',
          'Check rear-facing head-clearance limits before turning forward.',
        ],
        completedSteps: [],
      ),
      InstallGuide(
        id: 3, title: 'Forward-Facing Harness + Top Tether', stage: 'Forward-Facing Harness',
        method: 'ISOFIX + Top Tether', durationMinutes: 10, difficulty: 'Moderate',
        summary: 'Install a forward-facing harnessed seat and anchor the top tether.',
        steps: [
          'Adjust the seat shell to an approved upright forward-facing recline.',
          'Route lower anchors or lap-shoulder belt through the red belt path.',
          'Attach the top tether hook to the vehicle anchor behind the seat.',
          'Tighten the top tether until all slack is removed.',
          'Ensure harness straps sit at or ABOVE the child shoulders.',
          'Perform the 1-inch tug test and align chest clip at armpit level.',
        ],
        warnings: [
          'Always use the top tether for forward-facing harnessed seats.',
          'Do not exceed your vehicle lower anchor weight limit.',
        ],
        completedSteps: [],
      ),
      InstallGuide(
        id: 4, title: 'High-Back Booster Belt-Fit Check', stage: 'High-Back Booster',
        method: 'Vehicle 3-Point Belt', durationMinutes: 5, difficulty: 'Easy',
        summary: 'Verify proper lap and shoulder belt routing on every trip.',
        steps: [
          'Set booster flat against the vehicle seat back; attach LATCH if equipped.',
          'Adjust headrest so shoulder belt guide sits just above shoulders.',
          'Thread shoulder belt through the red guide across mid-collarbone.',
          'Position lap belt low and flat across upper thighs/hips.',
          'Confirm child sits upright with knees bent over the seat edge.',
        ],
        warnings: [
          'Never use a booster seat with a lap-only seat belt.',
          'Never place the shoulder belt behind the back or under the arm.',
        ],
        completedSteps: [],
      ),
    ];

    regulations = const [
      SafetyRegulation(
        id: 1, region: 'United States', standardCode: 'FMVSS 213 / 213a',
        title: 'Federal Child Restraint Standard',
        stageRule: 'Rear-facing recommended until max limit; booster until 145 cm',
        summary: 'Requires dynamic frontal and updated side-impact crash testing for all child restraint systems.',
        rearFacingMin: 'At least age 2 (longer to seat limit)', boosterRule: 'Height ≥ 145 cm for 5-step belt fit',
        effectiveDate: '2025-06-30', officialSource: 'NHTSA / eCFR 49 CFR 571.213',
      ),
      SafetyRegulation(
        id: 2, region: 'European Union', standardCode: 'UN R129 (i-Size)',
        title: 'Height-Based Side-Impact Standard',
        stageRule: 'Height-classified from 40 cm to 150 cm with mandatory side impact',
        summary: 'Mandates rear-facing until at least 15 months and height-based ISOFIX compatibility.',
        rearFacingMin: 'Mandatory until 15 months', boosterRule: 'Booster required up to 135–150 cm',
        effectiveDate: '2024-09-01', officialSource: 'UNECE Regulation No. 129',
      ),
      SafetyRegulation(
        id: 3, region: 'India', standardCode: 'AIS-145 / CMVR Rule 138',
        title: 'Automotive Child Restraint Guidance',
        stageRule: 'ISOFIX-ready passenger car safety rules and CRS guidance',
        summary: 'Aligns Indian vehicle anchorages with UN R44/R129-grade ISOFIX compatibility.',
        rearFacingMin: 'Recommended up to 15–24 months', boosterRule: 'CRS / booster advised until 135 cm',
        effectiveDate: '2024-01-01', officialSource: 'MoRTH / ARAI',
      ),
      SafetyRegulation(
        id: 4, region: 'Canada', standardCode: 'CMVSS 213 / 213.1',
        title: 'Canadian Motor Vehicle Safety Standards',
        stageRule: 'Mandatory National Safety Mark (NSM) & top tether usage',
        summary: 'Requires Canadian-certified seats, bilingual labels, and mandatory top tether hardware.',
        rearFacingMin: 'At least 10 kg & age 1', boosterRule: 'Typically 145 cm or age 9+',
        effectiveDate: '2024-05-01', officialSource: 'Transport Canada',
      ),
      SafetyRegulation(
        id: 5, region: 'Australia', standardCode: 'AS/NZS 1754',
        title: 'Child Restraint Systems Standard',
        stageRule: 'Mandatory top tether for rear & forward-facing seats',
        summary: 'Requires upper tether anchorages and strict rear-facing minimum age compliance.',
        rearFacingMin: 'Mandatory until 6 mo (2+ yrs ideal)', boosterRule: 'Booster required until age 7–10',
        effectiveDate: '2024-03-15', officialSource: 'Standards Australia / RACV',
      ),
    ];

    notifications = const [
      SafetyNotification(
        id: 1, title: 'Safety Recall Check Complete',
        body: 'No active recalls match your saved child-seat profiles.',
        category: 'Recall', severity: 'info', isRead: false, createdAt: '2026-12-30',
      ),
      SafetyNotification(
        id: 2, title: 'Cabin Heat Safety Reminder',
        body: 'Vehicle interiors rise 11°C in 10 minutes. Always check the back seat before locking.',
        category: 'Safety Tip', severity: 'warning', isRead: false, createdAt: '2026-12-29',
      ),
      SafetyNotification(
        id: 3, title: 'Booster Milestone Ready',
        body: 'Check shoulder belt routing and headrest height as your child nears 107 cm.',
        category: 'Milestone', severity: 'success', isRead: false, createdAt: '2026-12-28',
      ),
      SafetyNotification(
        id: 4, title: 'FMVSS 213a Side-Impact Update',
        body: 'New side-impact testing rules are live. Explore updated standards in Regulations.',
        category: 'Regulation', severity: 'info', isRead: false, createdAt: '2026-12-26',
      ),
    ];

    chatMessages = const [
      ChatMessage(
        id: 1, sender: 'assistant', topic: 'welcome', createdAt: 'now',
        content: "Hi! I'm the **SeatRight AI Safety Assistant**. Ask me about rear-facing transitions, ISOFIX/LATCH installation, chest-clip placement, winter coats, recalls, or regional laws.",
      ),
    ];

    children = const [
      ChildProfile(
        id: 1, name: 'Aarav', ageMonths: 14, weightKg: 10.4, heightCm: 78,
        vehicleModel: 'Honda CR-V 2024', hasIsofix: true, seatPosition: 'Rear Center',
        recommendedStage: 'Rear-Facing Infant', notes: 'Prefers rear-facing recline angle 3',
      ),
      ChildProfile(
        id: 2, name: 'Nora', ageMonths: 54, weightKg: 17.8, heightCm: 107,
        vehicleModel: 'Honda CR-V 2024', hasIsofix: true, seatPosition: 'Rear Right',
        recommendedStage: 'High-Back Booster', notes: 'Ready for high-back booster check',
      ),
    ];

    _recomputeLocalAdminOverview();
  }

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_kBaseUrlKey);
    if (savedUrl != null && savedUrl.isNotEmpty) api.baseUrl = savedUrl;
    api.token = prefs.getString(_kTokenKey);
    final savedTheme = prefs.getString(_kThemeModeKey);
    if (savedTheme == 'dark') themeMode = ThemeMode.dark;
    if (savedTheme == 'system') themeMode = ThemeMode.system;

    final userJson = prefs.getString(_kUserKey);
    if (userJson != null) {
      currentUser = UserProfile.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    }

    final childrenJson = prefs.getString(_kChildrenKey);
    if (childrenJson != null) {
      final list = jsonDecode(childrenJson) as List;
      children = list.map((e) => ChildProfile.fromJson(e as Map<String, dynamic>)).toList();
    }

    final progressJson = prefs.getString(_kGuideProgressKey);
    if (progressJson != null) {
      final map = jsonDecode(progressJson) as Map<String, dynamic>;
      guides = guides
          .map((g) => map.containsKey('${g.id}')
              ? g.copyWith(completedSteps: (map['${g.id}'] as List).map((e) => (e as num).toInt()).toList())
              : g)
          .toList();
    }

    await checkHealthAndSync();
    notifyListeners();
  }

  Future<void> toggleThemeMode() async {
    themeMode = themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeModeKey, themeMode == ThemeMode.dark ? 'dark' : 'light');
    notifyListeners();
  }

  Future<void> updateBaseUrl(String url) async {
    api.baseUrl = url.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrlKey, api.baseUrl);
    await checkHealthAndSync();
    notifyListeners();
  }

  Future<void> checkHealthAndSync() async {
    try {
      await api.get('/api/health');
      isBackendOnline = true;
      await refreshPublicData();
      if (api.token != null && api.token!.isNotEmpty) {
        await _refreshAuthedData();
      }
    } catch (_) {
      isBackendOnline = false;
    }
    notifyListeners();
  }

  Future<void> refreshPublicData() async {
    try {
      final sRes = await api.get('/api/seats');
      seats = (sRes['seats'] as List).map((e) => CarSeat.fromJson(e as Map<String, dynamic>)).toList();
      final gRes = await api.get('/api/guides');
      guides = (gRes['guides'] as List).map((e) => InstallGuide.fromJson(e as Map<String, dynamic>)).toList();
      final rRes = await api.get('/api/regulations');
      regulations = (rRes['regulations'] as List).map((e) => SafetyRegulation.fromJson(e as Map<String, dynamic>)).toList();
      final nRes = await api.get('/api/notifications');
      notifications = (nRes['notifications'] as List).map((e) => SafetyNotification.fromJson(e as Map<String, dynamic>)).toList();
    } catch (_) {
      isBackendOnline = false;
    }
  }

  Future<void> _refreshAuthedData() async {
    try {
      final meRes = await api.get('/api/auth/me');
      currentUser = UserProfile.fromJson(meRes['user'] as Map<String, dynamic>);
      final cRes = await api.get('/api/children');
      children = (cRes['children'] as List).map((e) => ChildProfile.fromJson(e as Map<String, dynamic>)).toList();
      final hRes = await api.get('/api/recommendations');
      recommendationHistory = (hRes['recommendations'] as List)
          .map((e) => RecommendationHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
      final mRes = await api.get('/api/ai/messages');
      final msgs = (mRes['messages'] as List).map((e) => ChatMessage.fromJson(e as Map<String, dynamic>)).toList();
      if (msgs.isNotEmpty) chatMessages = msgs;
      if (currentUser!.isAdmin) {
        await refreshAdminData();
      }
      await _persistLocalUserState();
    } catch (_) {
      // Keep local fallback state if token expired or offline
    }
  }

  Future<bool> login(String email, String password) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/login', {'email': email, 'password': password});
      isBackendOnline = true;
      api.token = res['token'] as String;
      currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
      await _persistLocalUserState();
      await refreshPublicData();
      await _refreshAuthedData();
      isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      // Offline demo login fallback
      isBackendOnline = false;
      final isAdmin = email.toLowerCase().contains('admin');
      currentUser = UserProfile(
        id: isAdmin ? 2 : 1,
        name: isAdmin ? 'Dr. Alex Rivera' : 'Maya Patel',
        email: email.trim().toLowerCase(),
        role: isAdmin ? 'admin' : 'parent',
        vehicleModel: 'Honda CR-V 2024',
        region: 'United States',
      );
      _recomputeLocalAdminOverview();
      await _persistLocalUserState();
      isBusy = false;
      notifyListeners();
      return true;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String vehicleModel,
    required String region,
  }) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/register', {
        'name': name,
        'email': email,
        'password': password,
        'vehicle_model': vehicleModel,
        'region': region,
      });
      isBackendOnline = true;
      api.token = res['token'] as String;
      currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
      await _persistLocalUserState();
      await refreshPublicData();
      await _refreshAuthedData();
      isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      isBackendOnline = false;
      currentUser = UserProfile(
        id: DateTime.now().millisecondsSinceEpoch,
        name: name,
        email: email,
        role: 'parent',
        vehicleModel: vehicleModel,
        region: region,
      );
      await _persistLocalUserState();
      isBusy = false;
      notifyListeners();
      return true;
    }
  }

  Future<bool> loginWithOAuth(String provider, {String? email, String? name}) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/oauth', {
        'provider': provider,
        'email': ?email,
        'name': ?name,
      });
      isBackendOnline = true;
      api.token = res['token'] as String;
      currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
      await _persistLocalUserState();
      await refreshPublicData();
      await _refreshAuthedData();
      isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      isBackendOnline = false;
      final isGoogle = provider.toLowerCase() == 'google';
      currentUser = UserProfile(
        id: DateTime.now().millisecondsSinceEpoch,
        name: name ?? (isGoogle ? 'Google Parent' : 'Apple Parent'),
        email: email ?? (isGoogle ? 'google.parent@seatright.app' : 'apple.parent@seatright.app'),
        role: 'parent',
        vehicleModel: 'Honda CR-V 2024',
        region: 'United States',
      );
      await _persistLocalUserState();
      isBusy = false;
      notifyListeners();
      return true;
    }
  }

  String? _localOtpCode;
  String? _localOtpPhone;
  String? _localResetCode;
  String? _localResetEmail;

  Future<String?> sendPhoneOtp(String phone) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/otp/send', {'phone': phone});
      isBackendOnline = true;
      isBusy = false;
      notifyListeners();
      return (res['demo_otp'] as String?) ?? '';
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return null;
    } catch (_) {
      isBackendOnline = false;
      _localOtpPhone = phone.trim();
      _localOtpCode = '482910';
      isBusy = false;
      notifyListeners();
      return _localOtpCode;
    }
  }

  Future<bool> verifyPhoneOtp(String phone, String code, {String name = 'SeatRight Parent'}) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/otp/verify', {
        'phone': phone,
        'code': code,
        'name': name,
      });
      isBackendOnline = true;
      api.token = res['token'] as String;
      currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
      await _persistLocalUserState();
      await refreshPublicData();
      await _refreshAuthedData();
      isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      isBackendOnline = false;
      if (code.trim() == _localOtpCode && phone.trim() == _localOtpPhone) {
        currentUser = UserProfile(
          id: DateTime.now().millisecondsSinceEpoch,
          name: name,
          email: 'phone.user@seatright.app',
          role: 'parent',
          vehicleModel: '',
          region: 'United States',
          phone: phone.trim(),
        );
        await _persistLocalUserState();
        isBusy = false;
        notifyListeners();
        return true;
      }
      errorMessage = 'Invalid verification code.';
      isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<String?> requestPasswordReset(String email) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/forgot-password', {'email': email});
      isBackendOnline = true;
      isBusy = false;
      notifyListeners();
      return (res['demo_reset_code'] as String?) ?? '';
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return null;
    } catch (_) {
      isBackendOnline = false;
      _localResetEmail = email.trim().toLowerCase();
      _localResetCode = '739204';
      isBusy = false;
      notifyListeners();
      return _localResetCode;
    }
  }

  Future<bool> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      await api.post('/api/auth/reset-password', {
        'email': email,
        'code': code,
        'new_password': newPassword,
      });
      isBackendOnline = true;
      isBusy = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      isBusy = false;
      notifyListeners();
      return false;
    } catch (_) {
      isBackendOnline = false;
      if (code.trim() == _localResetCode && email.trim().toLowerCase() == _localResetEmail) {
        isBusy = false;
        notifyListeners();
        return true;
      }
      errorMessage = 'Invalid or expired reset code.';
      isBusy = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> continueAsGuest() async {
    isBusy = true;
    errorMessage = null;
    notifyListeners();
    try {
      final res = await api.post('/api/auth/guest', {});
      isBackendOnline = true;
      api.token = res['token'] as String;
      currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
      await _persistLocalUserState();
      await refreshPublicData();
      isBusy = false;
      notifyListeners();
      return true;
    } catch (_) {
      isBackendOnline = false;
      currentUser = const UserProfile(
        id: 0,
        name: 'Guest Parent',
        email: 'guest@seatright.app',
        role: 'guest',
        vehicleModel: '',
        region: 'United States',
      );
      await _persistLocalUserState();
      isBusy = false;
      notifyListeners();
      return true;
    }
  }

  Future<void> logout() async {
    if (isBackendOnline && api.token != null) {
      try {
        await api.post('/api/auth/logout', {});
      } catch (_) {}
    }
    api.token = null;
    currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserKey);
    notifyListeners();
  }

  Future<String?> updateProfile({
    required String name,
    String? email,
    required String vehicleModel,
    required String region,
    required String phone,
    String address = '',
    String preferredLanguage = 'English',
    String photoAvatar = 'initials',
    bool notifRecalls = true,
    bool notifMilestones = true,
    bool notifTips = true,
    bool notifRegulations = true,
  }) async {
    if (currentUser == null) return 'Not signed in';
    final nextEmail = (email ?? currentUser!.email).trim().toLowerCase();
    if (isBackendOnline && api.token != null) {
      try {
        final res = await api.put('/api/auth/profile', {
          'name': name,
          'email': nextEmail,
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
        });
        currentUser = UserProfile.fromJson(res['user'] as Map<String, dynamic>);
        await _persistLocalUserState();
        notifyListeners();
        return null;
      } on ApiException catch (e) {
        return e.message;
      } catch (_) {}
    }
    currentUser = UserProfile(
      id: currentUser!.id,
      name: name,
      email: nextEmail,
      role: currentUser!.role,
      vehicleModel: vehicleModel,
      region: region,
      phone: phone,
      address: address,
      preferredLanguage: preferredLanguage,
      photoAvatar: photoAvatar,
      notifRecalls: notifRecalls,
      notifMilestones: notifMilestones,
      notifTips: notifTips,
      notifRegulations: notifRegulations,
      createdAt: currentUser!.createdAt,
    );
    await _persistLocalUserState();
    notifyListeners();
    return null;
  }

  Future<void> deleteAccount() async {
    if (isBackendOnline && api.token != null) {
      try {
        await api.delete('/api/auth/account');
      } catch (_) {}
    }
    api.token = null;
    currentUser = null;
    children = [];
    recommendationHistory = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kUserKey);
    await prefs.remove(_kChildrenKey);
    await prefs.remove(_kGuideProgressKey);
    notifyListeners();
  }

  Future<void> saveChild({
    int? id,
    required String name,
    required int ageMonths,
    required double weightKg,
    required double heightCm,
    required String vehicleModel,
    required bool hasIsofix,
    required String seatPosition,
    String notes = '',
  }) async {
    final payload = {
      'name': name,
      'age_months': ageMonths,
      'weight_kg': weightKg,
      'height_cm': heightCm,
      'vehicle_model': vehicleModel,
      'has_isofix': hasIsofix,
      'seat_position': seatPosition,
      'notes': notes,
    };
    if (isBackendOnline) {
      try {
        if (id == null) {
          final res = await api.post('/api/children', payload);
          children = [ChildProfile.fromJson(res['child'] as Map<String, dynamic>), ...children];
        } else {
          final res = await api.put('/api/children/$id', payload);
          final updated = ChildProfile.fromJson(res['child'] as Map<String, dynamic>);
          children = children.map((c) => c.id == id ? updated : c).toList();
        }
        await _persistLocalUserState();
        notifyListeners();
        return;
      } catch (_) {}
    }
    final stage = classifyStage(ageMonths, weightKg, heightCm).$1;
    if (id == null) {
      final local = ChildProfile(
        id: DateTime.now().millisecondsSinceEpoch,
        name: name, ageMonths: ageMonths, weightKg: weightKg, heightCm: heightCm,
        vehicleModel: vehicleModel, hasIsofix: hasIsofix, seatPosition: seatPosition,
        recommendedStage: stage, notes: notes,
      );
      children = [local, ...children];
    } else {
      children = children
          .map((c) => c.id == id
              ? ChildProfile(
                  id: id, name: name, ageMonths: ageMonths, weightKg: weightKg, heightCm: heightCm,
                  vehicleModel: vehicleModel, hasIsofix: hasIsofix, seatPosition: seatPosition,
                  recommendedStage: stage, notes: notes,
                )
              : c)
          .toList();
    }
    _recomputeLocalAdminOverview();
    await _persistLocalUserState();
    notifyListeners();
  }

  Future<void> deleteChild(int id) async {
    if (isBackendOnline) {
      try {
        await api.delete('/api/children/$id');
      } catch (_) {}
    }
    children = children.where((c) => c.id != id).toList();
    _recomputeLocalAdminOverview();
    await _persistLocalUserState();
    notifyListeners();
  }

  Future<RecommendationResult> generateRecommendation({
    int? childId,
    required String childName,
    required int ageMonths,
    required double weightKg,
    required double heightCm,
    required bool hasIsofix,
  }) async {
    if (isBackendOnline && api.token != null) {
      try {
        final res = await api.post('/api/recommendations', {
          'child_id': ?childId,
          'child_name': childName,
          'age_months': ageMonths,
          'weight_kg': weightKg,
          'height_cm': heightCm,
          'has_isofix': hasIsofix,
        });
        final result = RecommendationResult(
          childName: (res['child_name'] as String?) ?? childName,
          recommendedStage: (res['recommended_stage'] as String?) ?? '',
          rationale: (res['rationale'] as String?) ?? '',
          seats: (res['seats'] as List).map((e) => CarSeat.fromJson(e as Map<String, dynamic>)).toList(),
        );
        latestRecommendation = result;
        await _refreshAuthedData();
        notifyListeners();
        return result;
      } catch (_) {}
    }

    final (stage, rationale) = classifyStage(ageMonths, weightKg, heightCm);
    final scored = seats.map((s) {
      var score = 50;
      if (s.stage == stage) {
        score += 35;
      } else if (stage == 'Rear-Facing Infant' && s.stage == 'Convertible (Rear/Forward)') {
        score += 22;
      } else if (stage == 'High-Back Booster' && s.stage == 'Backless Booster') {
        score += 12;
      }
      if (weightKg >= s.minWeightKg && weightKg <= s.maxWeightKg) score += 10;
      if (heightCm >= s.minHeightCm && heightCm <= s.maxHeightCm) score += 10;
      if (ageMonths >= s.minAgeMonths && ageMonths <= s.maxAgeMonths) score += 6;
      if (hasIsofix && s.isofixCompatible) score += 4;
      final clamped = score > 99 ? 99 : score;
      return CarSeat(
        id: s.id, brand: s.brand, model: s.model, stage: s.stage,
        minAgeMonths: s.minAgeMonths, maxAgeMonths: s.maxAgeMonths,
        minWeightKg: s.minWeightKg, maxWeightKg: s.maxWeightKg,
        minHeightCm: s.minHeightCm, maxHeightCm: s.maxHeightCm,
        isofixCompatible: s.isofixCompatible, certification: s.certification,
        safetyRating: s.safetyRating, priceUsd: s.priceUsd,
        keyFeatures: s.keyFeatures, summary: s.summary, matchScore: clamped,
      );
    }).toList()
      ..sort((a, b) => (b.matchScore ?? 0).compareTo(a.matchScore ?? 0));

    final result = RecommendationResult(
      childName: childName,
      recommendedStage: stage,
      rationale: rationale,
      seats: scored.take(4).toList(),
    );
    latestRecommendation = result;
    recommendationHistory = [
      RecommendationHistoryItem(
        id: DateTime.now().millisecondsSinceEpoch,
        childName: childName,
        recommendedStage: stage,
        rationale: rationale,
        createdAt: DateTime.now().toIso8601String().substring(0, 10),
      ),
      ...recommendationHistory,
    ];
    _recomputeLocalAdminOverview();
    notifyListeners();
    return result;
  }

  Future<void> toggleGuideStep(int guideId, int stepIndex) async {
    final target = guides.firstWhere((g) => g.id == guideId);
    final updated = Set<int>.from(target.completedSteps);
    if (!updated.add(stepIndex)) {
      updated.remove(stepIndex);
    }
    final list = updated.toList()..sort();
    guides = guides.map((g) => g.id == guideId ? g.copyWith(completedSteps: list) : g).toList();
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final progressMap = {for (final g in guides) '${g.id}': g.completedSteps};
    await prefs.setString(_kGuideProgressKey, jsonEncode(progressMap));

    if (isBackendOnline && api.token != null) {
      try {
        await api.post('/api/guides/$guideId/progress', {'completed_steps': list});
      } catch (_) {}
    }
  }

  Future<void> markNotificationRead(int id) async {
    notifications = notifications.map((n) => n.id == id ? n.copyWith(isRead: true) : n).toList();
    notifyListeners();
    if (isBackendOnline) {
      try {
        await api.post('/api/notifications/$id/read', {});
      } catch (_) {}
    }
  }

  Future<void> markAllNotificationsRead() async {
    notifications = notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    if (isBackendOnline) {
      try {
        await api.post('/api/notifications/read-all', {});
      } catch (_) {}
    }
  }

  Future<void> sendAiMessage(String text, {ChildProfile? child}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      sender: 'user',
      content: clean,
      topic: 'question',
      createdAt: 'now',
    );
    chatMessages = [...chatMessages, userMsg];
    notifyListeners();

    if (isBackendOnline && api.token != null) {
      try {
        final res = await api.post('/api/ai/chat', {
          'message': clean,
          'child_id': ?child?.id,
        });
        chatMessages = [
          ...chatMessages,
          ChatMessage(
            id: (res['id'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch + 1,
            sender: 'assistant',
            content: (res['reply'] as String?) ?? '',
            topic: (res['topic'] as String?) ?? 'general',
            createdAt: (res['created_at'] as String?) ?? 'now',
          ),
        ];
        notifyListeners();
        return;
      } catch (_) {}
    }

    final (reply, topic) = _localAiReply(clean, child);
    chatMessages = [
      ...chatMessages,
      ChatMessage(
        id: DateTime.now().millisecondsSinceEpoch + 1,
        sender: 'assistant',
        content: reply,
        topic: topic,
        createdAt: 'now',
      ),
    ];
    _recomputeLocalAdminOverview();
    notifyListeners();
  }

  Future<void> clearAiChat() async {
    chatMessages = const [
      ChatMessage(
        id: 1, sender: 'assistant', topic: 'welcome', createdAt: 'now',
        content: "Chat cleared. Ask me anything about child car-seat safety!",
      ),
    ];
    notifyListeners();
    if (isBackendOnline && api.token != null) {
      try {
        await api.delete('/api/ai/messages');
      } catch (_) {}
    }
  }

  Future<void> refreshAdminData() async {
    if (isBackendOnline && api.token != null && currentUser?.isAdmin == true) {
      try {
        final oRes = await api.get('/api/admin/overview');
        adminOverview = AdminOverview.fromJson(oRes);
        final uRes = await api.get('/api/admin/users');
        adminUsers = (uRes['users'] as List).map((e) => UserProfile.fromJson(e as Map<String, dynamic>)).toList();
        notifyListeners();
        return;
      } catch (_) {}
    }
    _recomputeLocalAdminOverview();
    notifyListeners();
  }

  Future<void> adminAddSeat({
    required String brand,
    required String model,
    required String stage,
    required String certification,
    required int priceUsd,
    required String summary,
  }) async {
    if (isBackendOnline && api.token != null) {
      try {
        await api.post('/api/admin/seats', {
          'brand': brand, 'model': model, 'stage': stage, 'certification': certification,
          'price_usd': priceUsd, 'summary': summary, 'key_features': ['ISOFIX ready', 'Side-impact tested'],
        });
        await refreshPublicData();
        await refreshAdminData();
        return;
      } catch (_) {}
    }
    seats = [
      CarSeat(
        id: DateTime.now().millisecondsSinceEpoch,
        brand: brand, model: model, stage: stage, minAgeMonths: 0, maxAgeMonths: 96,
        minWeightKg: 2, maxWeightKg: 35, minHeightCm: 45, maxHeightCm: 135,
        isofixCompatible: true, certification: certification, safetyRating: 4.8,
        priceUsd: priceUsd, keyFeatures: const ['ISOFIX ready', 'Side-impact tested'], summary: summary,
      ),
      ...seats,
    ];
    _recomputeLocalAdminOverview();
    notifyListeners();
  }

  Future<void> adminDeleteSeat(int seatId) async {
    if (isBackendOnline && api.token != null) {
      try {
        await api.delete('/api/admin/seats/$seatId');
      } catch (_) {}
    }
    seats = seats.where((s) => s.id != seatId).toList();
    _recomputeLocalAdminOverview();
    notifyListeners();
  }

  Future<void> adminBroadcastAlert({
    required String title,
    required String body,
    required String category,
    required String severity,
  }) async {
    if (isBackendOnline && api.token != null) {
      try {
        await api.post('/api/admin/notifications', {
          'title': title, 'body': body, 'category': category, 'severity': severity,
        });
        await refreshPublicData();
        await refreshAdminData();
        return;
      } catch (_) {}
    }
    notifications = [
      SafetyNotification(
        id: DateTime.now().millisecondsSinceEpoch,
        title: title, body: body, category: category, severity: severity,
        isRead: false, createdAt: DateTime.now().toIso8601String().substring(0, 10),
      ),
      ...notifications,
    ];
    _recomputeLocalAdminOverview();
    notifyListeners();
  }

  void _recomputeLocalAdminOverview() {
    final stageMap = <String, int>{};
    for (final s in seats) {
      stageMap[s.stage] = (stageMap[s.stage] ?? 0) + 1;
    }
    adminOverview = AdminOverview(
      metrics: {
        'users': adminUsers.isEmpty ? 2 : adminUsers.length,
        'children': children.length,
        'seats': seats.length,
        'guides': guides.length,
        'regulations': regulations.length,
        'recommendations': recommendationHistory.length,
        'notifications': notifications.length,
        'ai_messages': chatMessages.length,
      },
      seatStages: stageMap,
    );
    if (adminUsers.isEmpty) {
      adminUsers = const [
        UserProfile(id: 1, name: 'Maya Patel', email: 'parent@seatright.app', role: 'parent', vehicleModel: 'Honda CR-V 2024', region: 'United States'),
        UserProfile(id: 2, name: 'Dr. Alex Rivera', email: 'admin@seatright.app', role: 'admin', vehicleModel: 'Toyota RAV4 Hybrid', region: 'United States'),
      ];
    }
  }

  Future<void> _persistLocalUserState() async {
    final prefs = await SharedPreferences.getInstance();
    if (api.token != null) await prefs.setString(_kTokenKey, api.token!);
    if (currentUser != null) await prefs.setString(_kUserKey, jsonEncode(currentUser!.toJson()));
    await prefs.setString(_kChildrenKey, jsonEncode(children.map((c) => c.toJson()).toList()));
  }

  static (String, String) classifyStage(int ageMonths, double weightKg, double heightCm) {
    if (ageMonths < 15 || (weightKg < 10 && heightCm < 78)) {
      return ('Rear-Facing Infant', 'Keep your child rear-facing to protect the head, neck, and spine.');
    }
    if (ageMonths < 30 || (weightKg < 16 && heightCm < 95)) {
      return ('Convertible (Rear/Forward)', 'Extended rear-facing offers up to 5× better head-neck crash protection.');
    }
    if (ageMonths < 54 || weightKg < 18 || heightCm < 102) {
      return ('Forward-Facing Harness', 'Use a 5-point harness with an anchored top tether for frontal crash protection.');
    }
    if (heightCm < 125 || ageMonths < 84) {
      return ('High-Back Booster', 'Guides the shoulder belt safely across the collarbone with side head protection.');
    }
    return ('Backless Booster', 'Raises the child to pass the 5-step adult seat-belt fit test.');
  }

  static (String, String) _localAiReply(String message, ChildProfile? child) {
    final q = message.toLowerCase();
    final ctx = child != null
        ? '\n\nFor ${child.name} (${child.ageLabel}, ${child.weightKg} kg, ${child.heightCm} cm), best-fit stage is ${child.recommendedStage}.'
        : '';
    if (q.contains('rear') || q.contains('forward') || q.contains('turn')) {
      return ('Keep your child rear-facing until reaching the seat maximum height or weight limit, keeping 2.5 cm of shell above the head.$ctx', 'orientation');
    }
    if (q.contains('isofix') || q.contains('latch') || q.contains('install') || q.contains('belt')) {
      return ('Use EITHER ISOFIX/LATCH lower anchors OR the vehicle seat belt (never both unless allowed). Perform the 1-inch tug test at the belt path and attach the top tether for forward-facing seats.$ctx', 'installation');
    }
    if (q.contains('chest') || q.contains('clip') || q.contains('harness') || q.contains('pinch')) {
      return ('Place the chest clip at armpit level, keep straps at/below shoulders when rear-facing (at/above when forward-facing), and verify no webbing slack passes the pinch test.$ctx', 'harness');
    }
    if (q.contains('coat') || q.contains('winter') || q.contains('jacket')) {
      return ('Remove bulky winter coats before buckling. Dress in thin layers, tighten the harness, and place a blanket over the straps.', 'seasonal');
    }
    return ('I can help with rear-facing vs forward-facing timing, ISOFIX/LATCH installation, harness checks, winter coat safety, recalls, and regional regulations.$ctx', 'general');
  }
}
