import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'routes/app_routes.dart';
import 'screens/splash_screen.dart';
import 'screens/intro_screen.dart';
import 'screens/invite_screen.dart';
import 'screens/id_setup_screen.dart';
import 'screens/password_setup_screen.dart';
import 'screens/done_screen.dart';
import 'screens/home/home_v2_screen.dart';
import 'screens/persona/persona_select_v2_screen.dart';
import 'screens/chat/chat_v2_screen.dart';
import 'screens/chat/chat_list_v2_screen.dart';
import 'screens/report/report_list_v2_screen.dart';
import 'screens/gift/gift_v2_screen.dart';
import 'screens/mypage/mypage_v2_screen.dart';
import 'screens/mypage/memory_screen.dart';
import 'screens/report/report_detail_v2_screen.dart';
import 'screens/gift/gift_purchase_v2_screen.dart';
import 'screens/gift/gift_received_v2_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/auth/signup_email_screen.dart';
import 'screens/auth/signup_password_screen.dart';
import 'screens/auth/signup_terms_screen.dart';
import 'screens/onboarding/onboarding_step1_screen.dart';
import 'screens/onboarding/onboarding_step2_screen.dart';
import 'screens/persona/persona_select_screen.dart';
import 'screens/chat/chat_screen.dart';
import 'screens/report/mind_report_screen.dart';
import 'screens/gift/gift_detail_screen.dart';
import 'screens/gift/received_gifts_screen.dart';
import 'screens/support/contact_screen.dart';
import 'screens/mypage/profile_edit_screen.dart';

/// 앱 루트 — 테마와 라우트 테이블을 구성한다.
class WithYouApp extends StatelessWidget {
  const WithYouApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'withyou+',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      // 스크롤 시 늘어지는(스트레치) 오버스크롤 효과 제거.
      scrollBehavior: const NoStretchScrollBehavior(),
      // 입력 필드 밖(빈 공간)을 탭하면 키보드를 자동으로 내린다.
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
        child: child,
      ),
      // 앱 진입은 항상 스플래시부터. 이후 로그인 상태에 따라 분기.
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.splash: (_) => const SplashScreen(),
        AppRoutes.intro: (_) => const IntroScreen(),
        AppRoutes.invite: (_) => const InviteScreen(),
        AppRoutes.signupId: (_) => const IdSetupScreen(),
        AppRoutes.signupPw: (_) => const PasswordSetupScreen(),
        AppRoutes.signupDone: (_) => const DoneScreen(),
        AppRoutes.homeV2: (_) => const HomeV2Screen(),
        AppRoutes.personaSelect: (_) => const PersonaSelectV2Screen(),
        AppRoutes.chatV2: (_) => const ChatV2Screen(),
        AppRoutes.chatListV2: (_) => const ChatListV2Screen(),
        AppRoutes.reportListV2: (_) => const ReportListV2Screen(),
        AppRoutes.giftV2: (_) => const GiftV2Screen(),
        AppRoutes.mypageV2: (_) => const MypageV2Screen(),
        AppRoutes.memoryV2: (_) => const MemoryScreen(),
        AppRoutes.reportDetailV2: (_) => const ReportDetailV2Screen(),
        AppRoutes.giftPurchaseV2: (_) => const GiftPurchaseV2Screen(),
        AppRoutes.giftReceivedV2: (_) => const GiftReceivedV2Screen(),
        AppRoutes.login: (_) => const LoginScreen(),
        AppRoutes.signupEmail: (_) => const SignupEmailScreen(),
        AppRoutes.signupPassword: (_) => const SignupPasswordScreen(),
        AppRoutes.signupTerms: (_) => const SignupTermsScreen(),
        AppRoutes.onboarding1: (_) => const OnboardingStep1Screen(),
        AppRoutes.onboarding2: (_) => const OnboardingStep2Screen(),
        AppRoutes.shell: (_) => const MainShell(),
        // 채팅 탭(최근 대화)으로 바로 진입
        AppRoutes.conversations: (_) => const MainShell(initialIndex: 1),
        AppRoutes.persona: (_) => const PersonaSelectScreen(),
        AppRoutes.chat: (_) => const ChatScreen(),
        AppRoutes.reportDetail: (_) => const MindReportScreen(),
        AppRoutes.giftDetail: (_) => const GiftDetailScreen(),
        AppRoutes.receivedGifts: (_) => const ReceivedGiftsScreen(),
        AppRoutes.contact: (_) => const ContactScreen(),
        AppRoutes.profileEdit: (_) => const ProfileEditScreen(),
      },
    );
  }
}

/// 스크롤 끝에서 콘텐츠가 늘어나는 스트레치/글로우 오버스크롤을 제거한다.
/// (마우스로 위·아래 스크롤 시 화면이 길게 늘어지는 현상 방지)
class NoStretchScrollBehavior extends MaterialScrollBehavior {
  const NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    // 인디케이터를 그리지 않고 자식을 그대로 반환.
    return child;
  }

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const ClampingScrollPhysics();
  }
}
