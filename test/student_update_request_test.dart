import 'package:flutter_test/flutter_test.dart';
import 'package:urbantutorsapp/models/profile_modals/student_profile_request_modal.dart';

StudentProfileUpdateRequest _request({String name = '', String mobile = ''}) =>
    StudentProfileUpdateRequest(
      userId: 7,
      name: name,
      mobile: mobile,
      boardId: 8,
      courseId: 92,
      subjectId: 550,
      price: 300,
      location: 'Delhi',
      state: 'Delhi',
      idType: '',
      remark: '',
      profilePicture: '',
      frontId: '',
      frontBack: '',
    );

void main() {
  test('the student name and mobile are sent', () {
    final json = _request(name: 'Asha', mobile: '9000000000').toJson();
    expect(json['student_name'], 'Asha');
    expect(json['mobile'], '9000000000');
  });

  test('blank fields are left out instead of erasing the saved value', () {
    final json = _request().toJson();
    expect(json.keys, isNot(contains('student_name')));
    expect(json.keys, isNot(contains('mobile')));
    expect(json.keys, isNot(contains('email')));
  });
}
