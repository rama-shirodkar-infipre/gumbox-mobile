import 'package:flutter/material.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _email;
  late final TextEditingController _passcode;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final defaultEmail = widget.store.isVendor
        ? 'vedvendor@gmail.com'
        : 'vedcustomer@gmail.com';
    _email = TextEditingController(text: defaultEmail);
    _passcode = TextEditingController(text: 'Admin@123');
  }

  @override
  void dispose() {
    _email.dispose();
    _passcode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    await widget.store.signIn(
      email: _email.text,
      password: _passcode.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vendor = widget.store.isVendor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GumboxHeroCard(
          padding: const EdgeInsets.all(22),
          borderRadius: 13,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                vendor ? 'VENDOR APP' : 'CUSTOMER APP',
                style: const TextStyle(
                  color: GumboxColors.lime,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                vendor ? 'Manage your service jobs' : 'Book with Gumbox',
                style: const TextStyle(
                  color: GumboxColors.white,
                  fontSize: 33,
                  height: 1.02,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                vendor
                    ? 'Manage applications, availability and earnings.'
                    : 'Explore services, payments and visits.',
                style: const TextStyle(
                  color: GumboxColors.darkMuted,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GumboxPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sign in',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 14),
              GumboxField(
                label: 'Email address',
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(),
                ),
              ),
              const SizedBox(height: 12),
              GumboxField(
                label: 'Password',
                child: TextField(
                  controller: _passcode,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: GumboxColors.muted,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GumboxButton(
                label: 'Sign in',
                isLoading: widget.store.isLoading,
                fullWidth: true,
                onPressed: widget.store.isLoading ? null : _submit,
              ),
              const SizedBox(height: 10),
              GumboxButton(
                label: vendor ? 'Register as a vendor' : 'Create free account',
                variant: GumboxButtonVariant.secondary,
                fullWidth: true,
                onPressed: () {
                  if (vendor) {
                    widget.store.openVendorRegister();
                  } else {
                    widget.store.openCustomerRegister();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CustomerRegisterScreen extends StatefulWidget {
  const CustomerRegisterScreen({super.key, required this.store});

  final GumboxStore store;

  @override
  State<CustomerRegisterScreen> createState() => _CustomerRegisterScreenState();
}

class _CustomerRegisterScreenState extends State<CustomerRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _cityName;
  bool _acceptedTerms = false;

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_acceptedTerms) {
      widget.store.showNotice('Please accept the Terms & Privacy Policy.');
      return;
    }
    final cityNames = widget.store.cities.map((c) => c.name).toList();
    final chosenCity = _cityName ?? (cityNames.isNotEmpty ? cityNames.first : '');
    if (chosenCity.isEmpty) {
      widget.store.showNotice('Cities are still loading from the server.');
      return;
    }
    await widget.store.registerCustomerAccount(
      name: _name.text,
      mobile: _mobile.text,
      email: _email.text,
      cityName: chosenCity,
      password: _password.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cityNames = widget.store.cities.map((c) => c.name).toList();
    final selectedCity =
        cityNames.contains(_cityName) ? _cityName : cityNames.firstOrNull;

    return GumboxPanel(
      padding: const EdgeInsets.all(18),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const GumboxPageTitle(
              eyebrow: 'Customer app',
              title: 'Create a free account',
              subtitle: 'Register to book home services and track visits.',
            ),
            GumboxField(
              label: 'Full name',
              child: TextFormField(
                controller: _name,
                validator: (v) =>
                    (v == null || v.trim().length < 2) ? 'Enter your name.' : null,
              ),
            ),
            const SizedBox(height: 12),
            GumboxField(
              label: 'Mobile number',
              child: TextFormField(
                controller: _mobile,
                keyboardType: TextInputType.phone,
                validator: (v) => RegExp(r'^[0-9]{10}$').hasMatch((v ?? '').trim())
                    ? null
                    : 'Enter a 10-digit mobile number.',
              ),
            ),
            const SizedBox(height: 12),
            GumboxField(
              label: 'Email address',
              child: TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => (v == null || !v.contains('@'))
                    ? 'Enter a valid email address.'
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            GumboxField(
              label: 'Password (min 12 characters)',
              child: TextFormField(
                controller: _password,
                obscureText: true,
                validator: (v) => (v == null || v.length < 12)
                    ? 'Password must be at least 12 characters.'
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            GumboxField(
              label: 'Pilot city',
              child: GumboxDropdown<String>(
                value: selectedCity,
                items: cityNames
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _cityName = v),
              ),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: () => setState(() => _acceptedTerms = !_acceptedTerms),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _acceptedTerms,
                        onChanged: (v) =>
                            setState(() => _acceptedTerms = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'I agree to the Gumbox Terms of Service and Privacy Policy.',
                        style: TextStyle(fontSize: 13.5, color: GumboxColors.ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            GumboxButton(
              label: 'Create account',
              isLoading: widget.store.isLoading,
              fullWidth: true,
              onPressed: widget.store.isLoading ? null : _submit,
            ),
            const SizedBox(height: 10),
            GumboxButton(
              label: 'Back to sign in',
              variant: GumboxButtonVariant.secondary,
              fullWidth: true,
              onPressed: widget.store.closeCustomerRegister,
            ),
          ],
        ),
      ),
    );
  }
}
