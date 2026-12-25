import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../api/models.dart';
import '../../api/providers.dart';
import '../../l10n/l10n.dart';
import '../../theme/theme.dart';
import '../../widgets/actions.dart';
import '../../widgets/format.dart';
import '../../widgets/states.dart';

const _listSeparator = ',';
const _percentTotal = 100;

/// Adds a book (optionally prefilled from the catalog) or edits one.
class EditBookScreen extends ConsumerWidget {
  const EditBookScreen(this.bookId, {super.key});

  final int bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final book = ref.watch(bookProvider(bookId));
    if (book.value case final detail?) return BookFormScreen(book: detail);
    return Scaffold(
      appBar: AppBar(),
      body: AsyncView(
        value: book,
        onRetry: () => ref.invalidate(bookProvider(bookId)),
        builder: (detail) => BookFormScreen(book: detail),
      ),
    );
  }
}

class BookFormScreen extends ConsumerStatefulWidget {
  const BookFormScreen({super.key, this.book, this.found});

  final Book? book;
  final SearchResult? found;

  @override
  ConsumerState<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends ConsumerState<BookFormScreen> {
  final _form = GlobalKey<FormState>();
  late final Book? _book = widget.book;
  late final SearchResult? _found = widget.found;
  late final _title = _field(_book?.title ?? _found?.title);
  late final _authors = _list(_book?.authors ?? _found?.authors);
  late final _translators = _list(_book?.translators);
  late final _publisher = _field(_book?.publisher ?? _found?.publisher);
  late final _isbn = _field(_book?.isbn ?? _found?.isbn);
  late final _published = _field(
    _book?.publicationDate ?? _found?.publicationDate,
  );
  late final _language = _field(_book?.language ?? _found?.language);
  late final _description = _field(_book?.description ?? _found?.description);
  late final _link = _field(_book?.link ?? _found?.link);
  late final _totalPage = _number(_book?.totalPage ?? _found?.totalPage);
  late final _realTotalPage = _number(_book?.realTotalPage);
  late final _series = _field(_book?.series?.name);
  late final _seriesNumber = _field(_book?.series?.number?.toString());
  late final _tags = _list(_book?.tags);
  late BookType _bookType = _book?.bookType ?? BookType.paperBook;
  late PageType _pageType = _book?.pageType ?? PageType.page;
  late bool _wishlist = _book?.wishlist ?? false;
  late bool _owned = _book?.owned ?? false;
  String? _coverPath;
  bool _saving = false;

  final _controllers = <TextEditingController>[];

  TextEditingController _field(String? value) {
    final controller = TextEditingController(text: value ?? '');
    _controllers.add(controller);
    return controller;
  }

  TextEditingController _list(List<String>? values) =>
      _field(values?.join('$_listSeparator '));

  TextEditingController _number(int? value) =>
      _field(value == null || value == 0 ? '' : '$value');

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static String? _text(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();

  static List<String> _split(TextEditingController c) => [
    for (final part in c.text.split(_listSeparator))
      if (part.trim().isNotEmpty) part.trim(),
  ];

  Future<void> _pickCover() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file != null && mounted) setState(() => _coverPath = file.path);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final seriesName = _text(_series);
    final fields = <String, dynamic>{
      'title': _title.text.trim(),
      'authors': _split(_authors),
      'translators': _split(_translators),
      'publisher': ?_text(_publisher),
      'isbn': ?_text(_isbn),
      'publicationDate': ?_text(_published),
      'language': ?_text(_language),
      'description': ?_text(_description),
      'link': ?_text(_link),
      'bookType': _bookType.name,
      'pageType': _pageType.wire,
      if (_pageType == PageType.percent)
        'totalPage': _percentTotal
      else
        'totalPage': int.tryParse(_totalPage.text) ?? 0,
      if (_pageType != PageType.page)
        'realTotalPage': int.tryParse(_realTotalPage.text) ?? 0,
      'wishlist': _wishlist,
      'owned': _owned,
      'tags': _split(_tags),
      'seriesName': ?seriesName,
      'seriesNumber': ?num.tryParse(_seriesNumber.text),
    };
    if (_book != null) {
      // A cleared field has to be sent, or the server keeps the old value.
      for (final (key, controller) in [
        ('publisher', _publisher),
        ('isbn', _isbn),
        ('publicationDate', _published),
        ('language', _language),
        ('description', _description),
        ('link', _link),
      ]) {
        fields[key] = controller.text.trim();
      }
      fields['seriesName'] = seriesName;
    } else if (_coverPath == null && _found?.coverUrl != null) {
      fields['coverUrl'] = _found!.coverUrl;
    }
    late BookDetail saved;
    final ok = await runAction(context, ref, (api) async {
      saved = _book == null
          ? await api.addBook(fields)
          : await api.updateBook(_book.id, fields);
      if (_coverPath case final path?) {
        await api.uploadCover(saved.id, path);
        PaintingBinding.instance.imageCache.clear();
      }
    });
    if (!mounted) return;
    if (!ok) {
      setState(() => _saving = false);
    } else if (_book == null) {
      final router = GoRouter.of(context)..go('/library');
      await router.push('/book/${saved.id}');
    } else {
      context.pop();
    }
  }

  Widget _input(
    TextEditingController controller,
    String label, {
    TextInputType? keyboard,
    int maxLines = 1,
    FormFieldValidator<String>? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: TextFormField(
      controller: controller,
      keyboardType: keyboard,
      minLines: 1,
      maxLines: maxLines,
      validator: validator,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Widget _choice<T>(
    String label,
    T value,
    List<T> values,
    String Function(T) name,
    ValueChanged<T> onChanged,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: Space.m),
    child: DropdownButtonFormField<T>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      style: Theme.of(context).textTheme.bodyLarge,
      items: [
        for (final v in values)
          DropdownMenuItem(value: v, child: Text(name(v))),
      ],
      onChanged: (v) => setState(() => onChanged(v as T)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(_book == null ? l10n.newBook : l10n.editBook),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: Space.s),
            child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? l10n.saving : l10n.save),
            ),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.m),
          child: Column(
            children: [
              _input(
                _title,
                l10n.title,
                maxLines: 3,
                validator: (v) => v!.trim().isEmpty ? l10n.titleRequired : null,
              ),
              _input(_authors, l10n.authorsField),
              _input(_translators, l10n.translatorsField),
              _choice(
                l10n.format,
                _bookType,
                BookType.values,
                (t) => bookTypeLabel(l10n, t),
                (t) => _bookType = t,
              ),
              _choice(
                l10n.trackBy,
                _pageType,
                PageType.values,
                (t) => pageTypeLabel(l10n, t),
                (t) => _pageType = t,
              ),
              if (_pageType != PageType.percent)
                _input(
                  _totalPage,
                  _pageType == PageType.page
                      ? l10n.totalPages
                      : l10n.totalChapters,
                  keyboard: TextInputType.number,
                ),
              if (_pageType != PageType.page)
                _input(
                  _realTotalPage,
                  l10n.paperPages,
                  keyboard: TextInputType.number,
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: _pickCover,
                  icon: Icon(
                    _coverPath == null ? Icons.image_outlined : Icons.check,
                  ),
                  label: Text(
                    _coverPath == null ? l10n.chooseCover : l10n.coverChosen,
                  ),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.ownCopy),
                value: _owned,
                onChanged: (v) => setState(() => _owned = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.onWishlist),
                value: _wishlist,
                onChanged: (v) => setState(() => _wishlist = v),
              ),
              _input(_series, l10n.series),
              _input(
                _seriesNumber,
                l10n.seriesNumber,
                keyboard: TextInputType.number,
              ),
              _input(_tags, l10n.tagsField),
              _input(_publisher, l10n.publisher),
              _input(_published, l10n.published),
              _input(_language, l10n.bookLanguage),
              _input(_isbn, l10n.isbn, keyboard: TextInputType.number),
              _input(_link, l10n.link, keyboard: TextInputType.url),
              _input(_description, l10n.description, maxLines: 8),
            ],
          ),
        ),
      ),
    );
  }
}
