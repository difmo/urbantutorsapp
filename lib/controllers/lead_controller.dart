import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:urbantutorsapp/models/lead__model.dart';
import 'package:urbantutorsapp/services/lead_service.dart';

class LeadController extends GetxController {
  final LeadService leadService = LeadService();

  var isLoading = false.obs;
  var studentLeads = <StudentLead>[].obs;

  Future<void> fetchLeads() async {
    isLoading.value = true;

    try {
      final response = await leadService.getLeads();
   
      studentLeads.assignAll(response.data);
      
      debugPrint("fromLeadcontroller");
   debugPrint('$studentLeads');
    }catch (e){
      debugPrint("ErrorFromLeadController");
      debugPrint(e.toString());
      Get.snackbar('Error', e.toString());
    }
    finally{
      isLoading.value = false;
    }
  }

  
}