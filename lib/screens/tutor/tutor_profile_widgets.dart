part of 'tutor_profile.dart';

class OptionInt {
  final int id;
  final String label;
  const OptionInt(this.id, this.label);
}

Future<List<int>?> _showMultiSelect(BuildContext context,
    {required String title,
    required List<OptionInt> options,
    required List<int> initial}) async {
  final Set<int> chosen = {...initial};
  return showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) {
            return StatefulBuilder(builder: (context, setSheetState) {
              final allSelected = options.isNotEmpty &&
                  options.every((o) => chosen.contains(o.id));

              return Column(children: [
                const SizedBox(height: 12),
                Container(
                    width: 40,
                    height: 5,
                    decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(10))),
                const SizedBox(height: 16),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, initial),
                          child: const Text('Cancel')),
                      FilledButton(
                          onPressed: () => Navigator.pop(ctx, chosen.toList()),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryColor,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Apply')),
                    ])),
                const Divider(),
                CheckboxListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: const Text('Select All',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  value: allSelected,
                  activeColor: AppColors.primaryColor,
                  onChanged: (v) {
                    setSheetState(() {
                      if (v == true) {
                        chosen.clear();
                        chosen.addAll(options.map((o) => o.id));
                      } else {
                        chosen.clear();
                      }
                    });
                  },
                ),
                Expanded(
                  child: ListView.builder(
                      controller: controller,
                      itemCount: options.length,
                      itemBuilder: (_, i) {
                        final o = options[i];
                        final checked = chosen.contains(o.id);
                        return CheckboxListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            title: Text(o.label),
                            value: checked,
                            activeColor: AppColors.primaryColor,
                            onChanged: (v) {
                              setSheetState(() {
                                if (v == true) {
                                  chosen.add(o.id);
                                } else {
                                  chosen.remove(o.id);
                                }
                              });
                            });
                      }),
                ),
              ]);
            });
          }));
}
