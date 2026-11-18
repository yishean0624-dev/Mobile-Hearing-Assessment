import 'package:flutter/material.dart';
import 'package:mobile_hearing_app/core/utils/app_translations.dart';
import 'package:mobile_hearing_app/core/services/global_settings.dart';
import 'package:mobile_hearing_app/core/storage/storage_manager.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(t('profile')),
        automaticallyImplyLeading: false,
      ),
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: ValueListenableBuilder(
                valueListenable: GlobalSettings.userName,
                builder: (context, name, _) => Column(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.blue.shade100,
                      child: const Icon(
                        Icons.person,
                        size: 50,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: GlobalSettings.userEmail,
                      builder: (ctx, email, _) => Text(
                        email,
                        style: const TextStyle(color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: Text(t('edit_profile')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const EditProfileScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(t('language')),
              subtitle: ValueListenableBuilder(
                valueListenable: GlobalSettings.language,
                builder: (c, lang, _) =>
                    Text(lang, style: const TextStyle(color: Colors.blue)),
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (c) => const LanguageScreen()),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: Text(
                t('logout'),
                style: const TextStyle(color: Colors.red),
              ),
              onTap: () =>
                  Navigator.pushNamedAndRemoveUntil(context, '/', (r) => false),
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _n;
  late TextEditingController _e;
  @override
  void dispose() {
    _n.dispose();
    _e.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _n = TextEditingController(text: GlobalSettings.userName.value);
    _e = TextEditingController(text: GlobalSettings.userEmail.value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(t('edit_profile'))),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 50,
              backgroundColor: Colors.blue,
              child: Icon(Icons.person, size: 50, color: Colors.white),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _n,
              decoration: const InputDecoration(labelText: "Name"),
            ),
            const SizedBox(height: 15),
            TextFormField(
              controller: _e,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                GlobalSettings.userName.value = _n.text;
                GlobalSettings.userEmail.value = _e.text;
                StorageManager.saveProfile();
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                minimumSize: const Size(double.infinity, 50),
              ),
              child: const Text("Save", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});
  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  void _setLang(String lang) {
    GlobalSettings.language.value = lang;
    StorageManager.saveProfile();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    String current = GlobalSettings.language.value;
    return Scaffold(
      appBar: AppBar(title: Text(t('language'))),
      backgroundColor: Colors.white,
      body: ListView(
        children: [
          ListTile(
            title: const Text("English"),
            trailing: current == "English"
                ? const Icon(Icons.check, color: Colors.blue)
                : null,
            onTap: () => _setLang("English"),
          ),
          ListTile(
            title: const Text("Bahasa Melayu"),
            trailing: current == "Bahasa Melayu"
                ? const Icon(Icons.check, color: Colors.blue)
                : null,
            onTap: () => _setLang("Bahasa Melayu"),
          ),
          ListTile(
            title: const Text("中文 (Chinese)"),
            trailing: current == "中文 (Chinese)"
                ? const Icon(Icons.check, color: Colors.blue)
                : null,
            onTap: () => _setLang("中文 (Chinese)"),
          ),
        ],
      ),
    );
  }
}
