import 'package:flutter/material.dart';
import 'package:untitled8/view/profile_page.dart';
import 'package:untitled8/view/search_page.dart';

import 'controller/user_controller.dart';
import 'core/network/apiservice.dart';
import 'core/network/user_service.dart';
import 'core/utils/shared_preference.dart';

void main() async{
  runApp(const MyApp());
  await SharedPrefs.init();
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context){
    final apiService = ApiService();
    final sharedPrefs = SharedPrefs();
    final userService = UserService(apiService: apiService);
    final userController = UserController(
      userService: userService,
      sharedPrefs: sharedPrefs,
    );

    return MaterialApp(
  title: "First App",
  debugShowCheckedModeBanner: false,
  home: SearchScreen(),
);
  }
}
