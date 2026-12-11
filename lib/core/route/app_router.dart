import 'package:go_router/go_router.dart';

import 'package:warunika/auth/otp_form.dart';
import 'package:warunika/auth/sign_in.dart';
import 'package:warunika/auth/sign_up.dart';
import 'package:warunika/auth/forgot_password.dart';
import 'package:warunika/navigation/main_navigation.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SignIn()),
    GoRoute(path: '/sign-up', builder: (context, state) => const SignUp()),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPassword(),
    ),
    GoRoute(path: '/otp', builder: (context, state) => const OtpForm()),
    GoRoute(
      path: '/main',
      builder: (context, state) => const MainNavigationScreen(),
    ),
  ],
);
