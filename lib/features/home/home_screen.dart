import 'package:farmvista/features/Auth/Login_screen.dart';
import 'package:farmvista/features/home/services/sell_api_service.dart';
import 'package:farmvista/features/home/services/crop_recommendation_api_service.dart';
import 'package:farmvista/features/home/services/soil_classification_api_service.dart';
import 'package:farmvista/features/home/model/crop_recommendation.dart';
import 'package:farmvista/features/home/model/soil_classification.dart';
import 'package:farmvista/features/home/crop_recommendation_results_page.dart';
import 'package:farmvista/features/home/soil_classification_results_page.dart';
import 'package:farmvista/features/home/utils/profit_calculator_screen.dart';
import 'package:farmvista/features/profile/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/translated_text.dart';

import '../plant_disease/plant_screen.dart';
import 'drawer.dart';
import 'sell_data_page.dart';
import '../service/translation_services.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late TabController _tabController;
  final _translationService = TranslationService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _translationService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showLogoutDialog() async {
    final cancelText = await _translationService.translate("Cancel");
    final logoutText = await _translationService.translate("Logout");
    final logoutQuestion =
    await _translationService.translate("Are you sure you want to logout?");
    final errorLoggingOut =
    await _translationService.translate("Error logging out");

    if (!mounted) return;

    showCupertinoDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return CupertinoAlertDialog(
          title: Text(
            logoutText,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Text(
              logoutQuestion,
              style: GoogleFonts.poppins(fontSize: 14),
            ),
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(
                cancelText,
                style: GoogleFonts.poppins(
                  color: CupertinoColors.systemGrey,
                ),
              ),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () async {
                Navigator.pop(dialogContext);

                showCupertinoDialog(
                  context: context,
                  builder: (context) => const Center(
                    child: CupertinoActivityIndicator(radius: 15),
                  ),
                );

                try {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LoginScreen(),
                      ),
                          (route) => false,
                    );
                  }
                } catch (e) {
                  if (mounted) Navigator.pop(context);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "$errorLoggingOut: $e",
                          style: GoogleFonts.poppins(color: Colors.white),
                        ),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                }
              },
              child: Text(
                logoutText,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Colors.grey[100],
      endDrawer: _buildDrawer(),
      body: Column(
        children: [
          _buildHeader(),
          const Gap(20),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _SowForm(),
                _buildSellTab(),
                ProfitCalculatorScreen(),
                PlantDiseaseDetectionScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final String userName = currentUser?.displayName ?? "Guest User";
    final String userEmail = currentUser?.email ?? "No email";

    return Drawer(
      backgroundColor: Colors.grey[100],
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF81C784)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white,
                  backgroundImage: currentUser?.photoURL != null
                      ? NetworkImage(currentUser!.photoURL!)
                      : null,
                  child: currentUser?.photoURL == null
                      ? Icon(
                    Icons.person,
                    color: Colors.green.shade900,
                    size: 40,
                  )
                      : null,
                ),
                const Gap(10),
                Text(
                  userName,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  userEmail,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.9),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                DrawerItem(
                  icon: Icons.person,
                  title: "Profile",
                  subtitle: "View and edit your profile",
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ProfileScreen()),
                    );
                  },
                ),
                Gap(12),
                DrawerItem(
                  icon: Icons.language_outlined,
                  title: "Language",
                  subtitle: "Manage language settings",
                  onTap: () => _showLanguageBottomSheet(),
                ),
                const SizedBox(height: 12),
                DrawerItem(
                  icon: Icons.settings,
                  title: "Settings",
                  subtitle: "App preferences and options",
                  onTap: () {},
                ),
                const SizedBox(height: 12),
                DrawerItem(
                  icon: Icons.logout,
                  title: "Logout",
                  subtitle: "Sign out from your account",
                  onTap: _showLogoutDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguageBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      isScrollControlled: true, // Allow full height if needed
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.7, // Limit height
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TranslatedText(
                    "Select Language",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      children: [
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "English", languageCode: 'en', isSelected: _translationService.currentLanguage == 'en'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "हिन्दी (Hindi)", languageCode: 'hi', isSelected: _translationService.currentLanguage == 'hi'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "मराठी (Marathi)", languageCode: 'mr', isSelected: _translationService.currentLanguage == 'mr'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "ಕನ್ನಡ (Kannada)", languageCode: 'kn', isSelected: _translationService.currentLanguage == 'kn'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "தமிழ் (Tamil)", languageCode: 'ta', isSelected: _translationService.currentLanguage == 'ta'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "తెలుగు (Telugu)", languageCode: 'te', isSelected: _translationService.currentLanguage == 'te'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "മലയാളം (Malayalam)", languageCode: 'ml', isSelected: _translationService.currentLanguage == 'ml'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "ਪੰਜਾਬੀ (Punjabi)", languageCode: 'pa', isSelected: _translationService.currentLanguage == 'pa'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "ગુજરાતી (Gujarati)", languageCode: 'gu', isSelected: _translationService.currentLanguage == 'gu'),
                        Divider(thickness: 0.8, color: Colors.grey.shade300),
                        _buildLanguageTile(context, setModalState, icon: Icons.language, title: "বাংলা (Bengali)", languageCode: 'bn', isSelected: _translationService.currentLanguage == 'bn'),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildLanguageTile(
      BuildContext context,
      StateSetter setModalState, {
        required IconData icon,
        required String title,
        required String languageCode,
        required bool isSelected,
      }) {
    return ListTile(
      leading: Icon(icon, color: Colors.blueAccent),
      title: Text(title),
      trailing:
      isSelected ? Icon(Icons.check_circle, color: Colors.green) : null,
      onTap: () async {
        await _translationService.setLanguage(languageCode);

        setModalState(() {});

        if (context.mounted) {
          Navigator.pop(context);

          final message = await _translationService
              .translate("Language changed successfully");

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: TranslatedText(message),
                backgroundColor: Colors.green,
                duration: const Duration(seconds: 2),
              ),
            );
          }
        }
      },
    );
  }

  Widget _buildHeader() {
    final User? currentUser = FirebaseAuth.instance.currentUser;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Calculate available height for the header
        final double headerHeight = MediaQuery.of(context).size.height * 0.28;
        final double effectiveHeight = headerHeight.clamp(220.0, 260.0);
        
        // Determine if we are in a compact layout
        final bool isCompact = effectiveHeight < 240;

        return Container(
          width: double.infinity,
          height: effectiveHeight,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF4CAF50)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: const BorderRadius.only(
              bottomLeft: Radius.circular(40),
              bottomRight: Radius.circular(40),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.green.withValues(alpha: 0.3),
                spreadRadius: 5,
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(), // Prevent scrolling, just resize
            child: SizedBox(
              height: effectiveHeight - 40, // Subtract padding
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SafeArea(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              RichText(
                                text: TextSpan(
                                  style: GoogleFonts.poppins(
                                    fontSize: isCompact ? 24 : 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: "Farm",
                                      style: TextStyle(color: Colors.lightGreenAccent.shade700),
                                    ),
                                    const TextSpan(
                                      text: "Vista",
                                      style: TextStyle(color: Colors.white),
                                    ),
                                  ],
                                ),
                              ),
                              if (!isCompact)
                                Text(
                                  "Smart Farming Assistant",
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: Colors.white70,
                                    letterSpacing: 1,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _scaffoldKey.currentState!.openEndDrawer(),
                          child: Container(
                            padding: EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: CircleAvatar(
                              radius: isCompact ? 18 : 22,
                              backgroundColor: Colors.white,
                              backgroundImage: currentUser?.photoURL != null
                                  ? NetworkImage(currentUser!.photoURL!)
                                  : null,
                              child: currentUser?.photoURL == null
                                  ? Icon(
                                      Icons.person, 
                                      color: Colors.green.shade900,
                                      size: isCompact ? 20 : 24,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: Container(
                      width: double.infinity,
                      height: isCompact ? 45 : 55,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        indicator: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        indicatorSize: TabBarIndicatorSize.tab,
                        labelColor: Colors.green.shade800,
                        unselectedLabelColor: Colors.white,
                        labelStyle: GoogleFonts.poppins(
                          fontSize: isCompact ? 11 : 13,
                          fontWeight: FontWeight.w600,
                        ),
                        unselectedLabelStyle: GoogleFonts.poppins(
                          fontSize: isCompact ? 11 : 13,
                          fontWeight: FontWeight.w500,
                        ),
                        dividerColor: Colors.transparent,
                        tabs: [
                          Tab(child: _TranslatedTabText('Soil')),
                          Tab(child: _TranslatedTabText("Sell")),
                          Tab(child: _TranslatedTabText("Profit")),
                          Tab(child: _TranslatedTabText("Disease")),
                        ],
                      ),
                    ),
                  ),
                  Gap(isCompact ? 5 : 10),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSellTab() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Center(
          child: SingleChildScrollView(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade50, Colors.green.shade100],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.2),
                          blurRadius: 15,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      size: constraints.maxHeight > 600 ? 70 : 50,
                      color: Colors.green.shade800,
                    ),
                  ),
                  Gap(constraints.maxHeight > 600 ? 30 : 15),
                  TranslatedText(
                    "Market Prices",
                    style: GoogleFonts.poppins(
                      fontSize: constraints.maxHeight > 600 ? 26 : 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Gap(constraints.maxHeight > 600 ? 12 : 8),
                  TranslatedText(
                    "Get real-time market prices from government mandis across India directly on your phone.",
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: Colors.grey.shade600,
                      height: 1.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  Gap(constraints.maxHeight > 600 ? 40 : 20),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () => _fetchMarketPrices(),
                      icon: const Icon(Icons.analytics_outlined, size: 22),
                      label: TranslatedText(
                        "Check Prices",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shadowColor: Colors.green.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  const Gap(20),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: Colors.blue.shade700,
                          size: 20,
                        ),
                        const Gap(12),
                        Expanded(
                          child: TranslatedText(
                            'Official data sourced from Govt. of India',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.blue.shade800,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _fetchMarketPrices() async {
    final fetchingText =
    await _translationService.translate('Fetching market prices...');
    final noDataText = await _translationService
        .translate('No market data available at the moment');
    final errorText =
    await _translationService.translate('Error fetching market prices');
    final retryText = await _translationService.translate('Retry');

    if (!mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator.adaptive(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                backgroundColor: Colors.white,
              ),
              const Gap(16),
              Text(
                fetchingText,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final sellDataList = await SellApiService.getAllSellData();


      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (!mounted) return;

      if (sellDataList.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              noDataText,
              style: GoogleFonts.poppins(),
            ),
            backgroundColor: Colors.redAccent,
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SellDataPage(
              sellDataList: sellDataList,
            ),
          ),
        );
      }
    } catch (e) {

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$errorText: $e',
            style: GoogleFonts.poppins(),
          ),
          backgroundColor: Colors.red,
          action: SnackBarAction(
            label: retryText,
            textColor: Colors.white,
            onPressed: () => _fetchMarketPrices(),
          ),
        ),
      );
    }
  }
}

class _TranslatedTabText extends StatefulWidget {
  final String text;

  const _TranslatedTabText(this.text);

  @override
  State<_TranslatedTabText> createState() => _TranslatedTabTextState();
}

class _TranslatedTabTextState extends State<_TranslatedTabText> {
  final _translationService = TranslationService();
  String _translatedText = '';

  @override
  void initState() {
    super.initState();
    _translationService.addListener(_onLanguageChanged);
    _loadTranslation();
  }

  @override
  void dispose() {
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    _loadTranslation();
  }

  Future<void> _loadTranslation() async {
    final translated = await _translationService.translate(widget.text);
    if (mounted) {
      setState(() {
        _translatedText = translated;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(_translatedText.isEmpty ? widget.text : _translatedText);
  }
}

class _SowForm extends StatefulWidget {
  @override
  State<_SowForm> createState() => _SowFormState();
}

class _SowFormState extends State<_SowForm> {
  bool knowsSoilType = false;
  String? soilColor, soilTexture, soilDrainage;
  final _translationService = TranslationService();

  final TextEditingController nitrogenController = TextEditingController();
  final TextEditingController phosphorusController = TextEditingController();
  final TextEditingController potassiumController = TextEditingController();
  final TextEditingController tempController = TextEditingController();
  final TextEditingController humidityController = TextEditingController();
  final TextEditingController phController = TextEditingController();
  final TextEditingController rainfallController = TextEditingController();
  final TextEditingController thresholdController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _translationService.addListener(_onLanguageChanged);
  }

  @override
  void dispose() {
    nitrogenController.dispose();
    phosphorusController.dispose();
    potassiumController.dispose();
    tempController.dispose();
    humidityController.dispose();
    phController.dispose();
    rainfallController.dispose();
    thresholdController.dispose();
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TranslatedText(
              "Soil Details",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TranslatedText(
                        "Enter soil details to get suggestions",
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Gap(18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.green.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.shade100),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: TranslatedText(
                      "Do you know the soil type?",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.green.shade900,
                      ),
                    ),
                  ),
                  Switch.adaptive(
                    value: knowsSoilType,
                    onChanged: (value) {
                      setState(() {
                        knowsSoilType = value;
                      });
                    },
                    activeTrackColor: Colors.green.shade700,
                    activeThumbColor: Colors.white,
                  ),
                ],
              ),
            ),
            const Gap(10),

          // Form Fields
          if (knowsSoilType) ...[
            // Form Fields
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 5),
                  ),
                ],
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TranslatedText(
                    "Soil Parameters",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade800,
                    ),
                  ),
                  const Gap(20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModernTextField(
                          controller: nitrogenController,
                          label: "Nitrogen (N)",
                          icon: Icons.science,
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: _buildModernTextField(
                          controller: phosphorusController,
                          label: "Phosphorus (P)",
                          icon: Icons.science,
                        ),
                      ),
                    ],
                  ),
                  const Gap(16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModernTextField(
                          controller: potassiumController,
                          label: "Potassium (K)",
                          icon: Icons.science,
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: _buildModernTextField(
                          controller: phController,
                          label: "pH Level",
                          icon: Icons.water_drop,
                        ),
                      ),
                    ],
                  ),
                  const Gap(24),
                  TranslatedText(
                    "Environmental Factors",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.green.shade800,
                    ),
                  ),
                  const Gap(20),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModernTextField(
                          controller: tempController,
                          label: "Temperature",
                          icon: Icons.thermostat,
                          suffix: "°C",
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: _buildModernTextField(
                          controller: humidityController,
                          label: "Humidity",
                          icon: Icons.water,
                          suffix: "%",
                        ),
                      ),
                    ],
                  ),
                  const Gap(16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildModernTextField(
                          controller: rainfallController,
                          label: "Rainfall",
                          icon: Icons.cloud,
                          suffix: "mm",
                        ),
                      ),
                      const Gap(16),
                      Expanded(
                        child: _buildModernTextField(
                          controller: thresholdController,
                          label: "Threshold",
                          icon: Icons.tune,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Gap(30),

            // Action Buttons
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _submitSoilData,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shadowColor: Colors.green.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.search, size: 24),
                    const Gap(10),
                    TranslatedText(
                      "Get Crop Recommendations",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const Gap(16),
          if (!knowsSoilType) ...[ // Changed from _showSoilClassification to knowsSoilType
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.orange.shade100),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.landscape, color: Colors.orange.shade800),
                      const Gap(10),
                      TranslatedText(
                        "Soil Classification",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.orange.shade900,
                        ),
                      ),
                    ],
                  ),
                  const Gap(16),
                  _TranslatedDropdownField(
                    label: "Soil Color",
                    items: const ['Red', 'Black','brown'],
                    onChanged: (val) => setState(() => soilColor = val),
                  ),
                  const Gap(12),
                  _TranslatedDropdownField(
                    label: "Soil Texture",
                    items: const ['Sticky', 'Gritty', 'Smooth'],
                    onChanged: (val) => setState(() => soilTexture = val),
                  ),
                  const Gap(12),
                  _TranslatedDropdownField(
                    label: "Soil Drainage",
                    items: const ['Slow', 'Fast', 'Medium'],
                    onChanged: (val) => setState(() => soilDrainage = val),
                  ),
                  const Gap(20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _submitSoilClassification,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: TranslatedText(
                        "Classify Soil Type",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const Gap(40),
        ],
      ),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TranslatedText(
          label,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
        const Gap(6),
        Container(
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
            decoration: InputDecoration(
              hintText: "0.0",
              hintStyle: GoogleFonts.poppins(color: Colors.grey.shade400),
              prefixIcon: Icon(icon, size: 18, color: Colors.green.shade300),
              suffixText: suffix,
              suffixStyle: GoogleFonts.poppins(color: Colors.grey.shade500, fontSize: 12),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  void _submitSoilData() async {
    if (nitrogenController.text.isEmpty ||
        phosphorusController.text.isEmpty ||
        potassiumController.text.isEmpty ||
        tempController.text.isEmpty ||
        humidityController.text.isEmpty ||
        phController.text.isEmpty ||
        rainfallController.text.isEmpty ||
        thresholdController.text.isEmpty) {
      final message =
      await _translationService.translate("Please fill all fields");

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: TranslatedText(message, style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final request = CropRecommendationRequest(
        n: double.parse(nitrogenController.text),
        p: double.parse(phosphorusController.text),
        k: double.parse(potassiumController.text),
        temperature: double.parse(tempController.text),
        humidity: double.parse(humidityController.text),
        ph: double.parse(phController.text),
        rainfall: double.parse(rainfallController.text),
        threshold: double.parse(thresholdController.text),
      );

      final response =
      await CropRecommendationApiService.getCropRecommendations(request);

      if (!mounted) return;
      Navigator.of(context).pop();

      if (response.success && response.recommendations.isNotEmpty) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CropRecommendationResultsPage(
              recommendations: response.recommendations,
              soilData: request.toJson(),
            ),
          ),
        );
      } else {
        final message = response.message.isNotEmpty
            ? response.message
            : await _translationService
            .translate("No crop recommendations found");

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: TranslatedText(message, style: GoogleFonts.poppins()),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();

      final errorText = await _translationService.translate("Error");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$errorText: $e", style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _submitSoilClassification() async {
    if (soilColor == null || soilTexture == null || soilDrainage == null) {
      final message = await _translationService
          .translate("Please select all soil characteristics");

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message, style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final request = SoilClassificationRequest(
        color: soilColor!,
        texture: soilTexture!,
        drainage: soilDrainage!,
      );

      final response = await SoilClassificationApiService.classifySoil(request);

      if (!mounted) return;
      Navigator.of(context).pop();

      if (response.success && response.predictedSoilType != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SoilClassificationResultsPage(
              predictedSoilType: response.predictedSoilType!,
              suitableCrops: response.suitableCrops ?? [],
              soilInputs: {
                'Color': soilColor!,
                'Texture': soilTexture!,
                'Drainage': soilDrainage!,
              },
            ),
          ),
        );
      } else {
        final message = response.message.isNotEmpty
            ? response.message
            : await _translationService.translate("Failed to classify soil");

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message, style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();

      final errorText = await _translationService.translate("Error");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("$errorText: $e", style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

class _TranslatedDropdownField extends StatefulWidget {
  final String label;
  final List<String> items;
  final Function(String?) onChanged;

  const _TranslatedDropdownField({
    required this.label,
    required this.items,
    required this.onChanged,
  });

  @override
  State<_TranslatedDropdownField> createState() =>
      _TranslatedDropdownFieldState();
}

class _TranslatedDropdownFieldState extends State<_TranslatedDropdownField> {
  final _translationService = TranslationService();
  String _translatedLabel = '';
  Map<String, String> _translatedItems = {};
  String? _selectedValue;
  String _currentLanguage = '';

  @override
  void initState() {
    super.initState();
    _translatedLabel = widget.label;
    _currentLanguage = _translationService.currentLanguage;
    _translationService.addListener(_onLanguageChanged);
    _loadTranslations();
  }

  @override
  void dispose() {
    _translationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    if (_currentLanguage != _translationService.currentLanguage) {
      setState(() {
        _currentLanguage = _translationService.currentLanguage;
        _selectedValue = null;
      });
      _loadTranslations();
    }
  }

  Future<void> _loadTranslations() async {
    final translatedLabel = await _translationService.translate(widget.label);

    final Map<String, String> translatedItems = {};
    for (String item in widget.items) {
      final translated = await _translationService.translate(item);
      translatedItems[item] = translated;
    }

    if (mounted) {
      setState(() {
        _translatedLabel = translatedLabel;
        _translatedItems = translatedItems;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: _selectedValue,
      key: ValueKey('${widget.label}_$_currentLanguage'),
      decoration: InputDecoration(
        labelText: _translatedLabel,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.green, width: 2),
        ),
      ),
      items: widget.items.map((String item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(
            _translatedItems[item] ?? item,
            key: ValueKey('${item}_$_currentLanguage'),
          ),
        );
      }).toList(),
      onChanged: (String? newValue) {
        setState(() {
          _selectedValue = newValue;
        });
        widget.onChanged(newValue);
      },
    );
  }
}
