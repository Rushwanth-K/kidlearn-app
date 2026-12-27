import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import 'home_screen.dart';

const Color _purple = Color(0xFF3C3489);
const Color _ink = Color(0xFF26215C);
const Color _red = Color(0xFFC93636);
const Color _pageBg = Color(0xFFF6F4FF);
const Color _fieldBg = Color(0xFFF3F1FB);
const Color _border = Color(0xFFDDD9F3);

class ChildProfileScreen extends StatefulWidget {
  final int parentId;
  const ChildProfileScreen({super.key, required this.parentId});

  @override
  State<ChildProfileScreen> createState() => _ChildProfileScreenState();
}

class _ChildProfileScreenState extends State<ChildProfileScreen> {
  final nameController = TextEditingController();
  int selectedAge = 3;
  int selectedAvatar = 1;
  final List<String> selectedInterests = [];
  bool isLoading = false;
  String errorMessage = '';

  static const List<String> avatars = ['🐶', '🐱', '🐻', '🦁', '🐸', '🦊'];
  static const List<String> interests = [
    'Animals', 'Art', 'Numbers', 'Nature', 'Music', 'Stories', 'Science', 'Sports'
  ];

  // Younger children need an interest; from age 8 it is optional
  bool get interestsRequired => selectedAge < 8;

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> handleSave() async {
    final name = nameController.text.trim();
    if (name.isEmpty) {
      setState(() => errorMessage = 'Please enter child name');
      return;
    }
    if (interestsRequired && selectedInterests.isEmpty) {
      setState(() => errorMessage = 'Please select at least one interest');
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    final result = await ApiService.addChild(
      parentId: widget.parentId,
      name: name,
      age: selectedAge,
      interests: selectedInterests.join(','),
      avatar: selectedAvatar,
    );
    if (!mounted) return;

    if (result['childId'] != null) {
      await ApiService.saveChildId(result['childId']);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomeScreen()),
      );
    } else {
      setState(() {
        isLoading = false;
        errorMessage = result['error'] ?? 'Something went wrong';
      });
    }
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(text,
        style: const TextStyle(
            fontSize: 15, fontWeight: FontWeight.w800, color: _ink)),
  );

  Widget _ageButton(IconData icon, String tip, bool enabled, int change) {
    return IconButton.filled(
      tooltip: tip,
      iconSize: 28,
      style: IconButton.styleFrom(
        backgroundColor: _purple,
        foregroundColor: Colors.white,
        minimumSize: const Size(52, 52),
      ),
      onPressed:
      enabled ? () => setState(() => selectedAge += change) : null,
      icon: Icon(icon),
    );
  }

  Widget _avatarPicker() {
    return Column(
      children: [
        // The chosen avatar, with a small bounce when it changes
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutBack,
          transitionBuilder: (child, animation) =>
              ScaleTransition(scale: animation, child: child),
          child: CircleAvatar(
            key: ValueKey(selectedAvatar),
            radius: 46,
            backgroundColor: _fieldBg,
            child: Text(avatars[selectedAvatar - 1],
                style: const TextStyle(fontSize: 52)),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: List.generate(avatars.length, (index) {
            final selected = selectedAvatar == index + 1;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => selectedAvatar = index + 1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? const Color(0xFFE4E1F8) : _fieldBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: selected ? _purple : _border, width: 2),
                ),
                child:
                Text(avatars[index], style: const TextStyle(fontSize: 24)),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _form() {
    OutlineInputBorder outline(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: 2),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _avatarPicker(),
        _label('Child’s name'),
        TextField(
          controller: nameController,
          textCapitalization: TextCapitalization.words,
          maxLength: 100,
          decoration: InputDecoration(
            hintText: 'Enter name',
            counterText: '',
            prefixIcon: const Icon(Icons.child_care, color: _purple),
            filled: true,
            fillColor: _fieldBg,
            enabledBorder: outline(_border),
            focusedBorder: outline(_purple),
          ),
        ),
        _label('Age'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _ageButton(Icons.remove, 'Lower age', selectedAge > 1, -1),
            Text(
              '$selectedAge ${selectedAge == 1 ? 'year' : 'years'}',
              style: const TextStyle(
                  fontSize: 24, fontWeight: FontWeight.w800, color: _ink),
            ),
            _ageButton(Icons.add, 'Raise age', selectedAge < 18, 1),
          ],
        ),
        _label(interestsRequired ? 'Interests' : 'Interests (optional)'),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: interests.map((label) {
            final selected = selectedInterests.contains(label);
            return FilterChip(
              label: Text(label),
              selected: selected,
              selectedColor: _purple,
              backgroundColor: _fieldBg,
              checkmarkColor: Colors.white,
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : _ink,
              ),
              onSelected: (on) => setState(() {
                on
                    ? selectedInterests.add(label)
                    : selectedInterests.remove(label);
              }),
            );
          }).toList(),
        ),
        if (errorMessage.isNotEmpty)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFEBEB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(errorMessage,
                style: const TextStyle(
                    color: Color(0xFFB3261E), fontWeight: FontWeight.w700)),
          ),
        const SizedBox(height: 22),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: isLoading ? null : handleSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: _red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: isLoading
                ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                  color: Colors.white, strokeWidth: 3),
            )
                : const Text('Save profile',
                style:
                TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: _pageBg,
        body: SingleChildScrollView(
          child: Stack(
            children: [
              Container(
                height: topPad + 180,
                decoration: const BoxDecoration(
                  color: _purple,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    20, topPad + 24, 20, bottomPad + 24),
                child: Column(
                  children: [
                    const Text('Create child profile',
                        style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    const Text('Tell us about your child',
                        style: TextStyle(color: Color(0xFFD9D6F5))),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x293C3489),
                            blurRadius: 18,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: _form(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}