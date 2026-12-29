import 'package:flutter/material.dart';
import 'package:urbantutorsapp/screens/shared/wallet_view.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';

class TutorCoinsScreen extends StatelessWidget {
  const TutorCoinsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(appBar: PageBar('Wallet'), body: WalletView());
}
