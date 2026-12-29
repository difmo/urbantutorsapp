import 'package:dio/dio.dart';
import 'package:urbantutorsapp/models/transaction_models.dart';
import 'package:urbantutorsapp/services/api_service.dart';

import 'package:urbantutorsapp/utils/api_config.dart';

class TransactionService {
  /// POST form-data: { user_id }
  Future<TransactionsPayload> fetchTransactions(int userId) async {
    final form = FormData.fromMap({'user_id': userId.toString()});
    final res = await ApiService.post(ApiConfig.transactionView, form);
    return TransactionsPayload.fromJson(res.data as Map<String, dynamic>);
  }
}
