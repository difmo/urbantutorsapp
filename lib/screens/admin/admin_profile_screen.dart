import 'package:urbantutorsapp/utils/notify.dart';
import 'package:urbantutorsapp/widgets/locality_field.dart';
import 'package:urbantutorsapp/utils/email_utils.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:urbantutorsapp/utils/current_place.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:urbantutorsapp/controllers/profile_update_controller.dart';
import 'package:urbantutorsapp/screens/controllers/masterdata_controller.dart';
import 'package:urbantutorsapp/screens/controllers/location_controller.dart';
import 'package:urbantutorsapp/widgets/ui/ui.dart';
import 'package:urbantutorsapp/utils/storage_helper.dart';

part 'admin_profile_screen_state.dart';
part 'admin_profile_screen_actions.dart';
part 'admin_profile_screen_widgets.dart';

class AdminProfileScreen extends StatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  State<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends _AdminProfileScreenActions {
  @override
  Widget build(BuildContext context) {
    return Obx(() => FormPage(
          title: 'Edit profile',
          formKey: _formKey,
          loading: _p.isLoading.value && _p.adminProfileData.value == null,
          busy: _saving,
          action: 'Save changes',
          onAction: _save,
          children: [
            Row(
              children: [
                Expanded(
                  child: PhotoField(
                      image: _imageFor(_profileImage, _profileImageUrl),
                      name: _fullNameCtrl.text,
                      onTap: _showProfilePickerOptions),
                ),
                Expanded(
                  child: PhotoField(
                      image: _imageFor(_agencyLogo, _agencyLogoUrl),
                      name: _agencyNameCtrl.text,
                      icon: Icons.storefront_outlined,
                      label: 'logo',
                      onTap: _showAgencyPickerOptions),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FormSection('Contact person', children: [
              AppField('Full name', _fullNameCtrl),
              AppField.phone('Phone number', _phoneCtrl),
              AppField('Email', _emailCtrl,
                  hint: 'name@example.com',
                  keyboard: TextInputType.emailAddress,
                  validator: validateEmail),
            ]),
            FormSection('Your bureau', children: [
              AppField('Agency name', _agencyNameCtrl),
              AppField('Years in business', _bussinessInYearCtrl,
                  keyboard: TextInputType.number, digits: 3),
            ]),
            FormSection('Address', children: [
              LocalityField(
                controller: _localityCtrl,
                location: _loc,
                decoration: (suffix) =>
                    InputDecoration(labelText: 'Locality', suffixIcon: suffix),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Please enter your locality'
                    : null,
              ),
              AppField(
                'Pincode',
                _zipcodeCtrl,
                keyboard: TextInputType.number,
                digits: 6,
                optional: true,
                validator: (v) => (v ?? '').isEmpty ? null : validatePincode(v),
              ),
              UseLocationButton(
                  busy: _locating, onPressed: _getCurrentLocation),
            ]),
            FormSection('Social pages', children: [
              AppField('Facebook page', _fbPageLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
              AppField('Instagram page', _instaLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
              AppField('WhatsApp group or community', _teleLinkCtrl,
                  keyboard: TextInputType.url, optional: true),
            ]),
            FormSection('Bank account',
                note: 'Used to send you payments.',
                children: [
                  AppField('Account holder name', _accountHolderNameCtrl),
                  AppField('Bank name', _bankNameCtrl),
                  AppField('Account number', _accountNumberCtrl,
                      keyboard: TextInputType.number, digits: 18),
                  AppField('IFSC code', _ifscCodeCtrl,
                      capitals: TextCapitalization.characters,
                      formatters: [UpperCaseTextFormatter()]),
                ]),
          ],
        ));
  }
}
