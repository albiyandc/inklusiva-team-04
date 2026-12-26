import '../partner_registration/partner_registration_page.dart';

class CustomerRegistrationPage extends AccountRegistrationPage {
  const CustomerRegistrationPage({
    super.key,
    super.signupApi,
    super.authApi,
    super.customerApi,
  }) : super(customer: true);
}
