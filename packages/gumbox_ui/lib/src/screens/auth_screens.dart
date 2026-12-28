import 'package:flutter/material.dart';
import '../api_client.dart';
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
  late final TextEditingController _apiUrl;
  bool _useLiveApi = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    final demoEmail = widget.store.isVendor
        ? 'vedvendor@gmail.com'
        : 'vedcustomer@gmail.com';
    _email = TextEditingController(text: demoEmail);
    _passcode = TextEditingController(text: 'Admin@123');
    _apiUrl = TextEditingController(text: widget.store.api.baseUrl);
  }

  @override
  void dispose() {
    _email.dispose();
    _passcode.dispose();
    _apiUrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_useLiveApi) {
      widget.store.api.updateBaseUrl(_apiUrl.text);
      await widget.store.signInLiveApi(
        email: _email.text,
        password: _passcode.text,
      );
    } else {
      await widget.store.signInDemo(
        email: _email.text,
        passcode: _passcode.text,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vendor = widget.store.isVendor;
    final demoEmail =
        vendor ? 'vedvendor@gmail.com' : 'vedcustomer@gmail.com';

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
              const SizedBox(height: 12),
              // Subtle mode switcher so user can use either demo preview or live Laravel API
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2ED),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  children: [
                    _ModeChip(
                      label: 'Demo mode',
                      selected: !_useLiveApi,
                      onTap: () => setState(() {
                        _useLiveApi = false;
                        _email.text = demoEmail;
                        _passcode.text = 'Admin@123';
                      }),
                    ),
                    _ModeChip(
                      label: 'Live API',
                      selected: _useLiveApi,
                      onTap: () => setState(() {
                        _useLiveApi = true;
                        _email.text = demoEmail;
                        _passcode.text = 'Admin@123';
                      }),
                    ),
                  ],
                ),
              ),
              if (_useLiveApi) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: GumboxField(
                        label: 'API base URL',
                        child: TextField(
                          controller: _apiUrl,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            hintText: GumboxApiClient.defaultHost,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GumboxButton(
                      label: 'Test',
                      variant: GumboxButtonVariant.secondary,
                      onPressed: () {
                        widget.store.api.updateBaseUrl(_apiUrl.text);
                        widget.store.checkApiHealth();
                      },
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              GumboxField(
                label: _useLiveApi ? 'Email address' : 'Demo username',
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  decoration: const InputDecoration(),
                ),
              ),
              const SizedBox(height: 12),
              GumboxField(
                label: _useLiveApi ? 'Password' : 'Demo passcode',
                child: TextField(
                  controller: _passcode,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: GumboxColors.muted,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GumboxButton(
                label: widget.store.isLoading
                    ? 'Signing in…'
                    : (_useLiveApi ? 'Sign in' : 'Enter demo'),
                onPressed: widget.store.isLoading ? null : _submit,
              ),
              const SizedBox(height: 10),
              GumboxButton(
                label: vendor ? 'Register as a vendor' : 'Create free account',
                variant: GumboxButtonVariant.secondary,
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

class _ModeChip extends StatelessWidget {
  const _ModeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? GumboxColors.leaf : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? GumboxColors.white : GumboxColors.ink,
            ),
          ),
        ),
      ),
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
  final _name = TextEditingController(text: 'Demo Customer');
  final _mobile = TextEditingController(text: '9000000000');
  final _email = TextEditingController(text: 'new.customer@gumbox.example');
  final _password = TextEditingController();
  late String _cityName;
  bool _liveApi = false;

  @override
  void initState() {
    super.initState();
    _cityName = widget.store.selectedCityName;
  }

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
    await widget.store.registerCustomerAccount(
      name: _name.text,
      mobile: _mobile.text,
      email: _email.text,
      cityName: _cityName,
      password: _liveApi ? _password.text : null,
      liveApi: _liveApi,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cityNames = widget.store.cities.map((c) => c.name).toList();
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
              subtitle: 'Use sample contact details for this prototype.',
            ),
            Container(
              padding: const EdgeInsets.all(3),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F2ED),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Row(
                children: [
                  _ModeChip(
                    label: 'Demo account',
                    selected: !_liveApi,
                    onTap: () => setState(() => _liveApi = false),
                  ),
                  _ModeChip(
                    label: 'Live API',
                    selected: _liveApi,
                    onTap: () => setState(() => _liveApi = true),
                  ),
                ],
              ),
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
            if (_liveApi) ...[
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
            ],
            GumboxField(
              label: 'Pilot city',
              child: GumboxDropdown<String>(
                value: _cityName,
                items: cityNames
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _cityName = v);
                },
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                GumboxButton(
                  label: _liveApi ? 'Create account' : 'Create demo account',
                  onPressed: widget.store.isLoading ? null : _submit,
                ),
                GumboxButton(
                  label: 'Back to sign in',
                  variant: GumboxButtonVariant.secondary,
                  onPressed: widget.store.closeCustomerRegister,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
