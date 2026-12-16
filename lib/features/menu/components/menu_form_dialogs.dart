import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:romeu_lanches_admin/core/di/app_dependencies.dart';
import 'package:romeu_lanches_admin/core/format/currency.dart';
import 'package:romeu_lanches_admin/core/network/api_exception.dart';
import 'package:romeu_lanches_admin/models/addition.dart';
import 'package:romeu_lanches_admin/models/category.dart';
import 'package:romeu_lanches_admin/models/product.dart';

const _darkBrown = Color(0xFF2A1F17);
const _mutedText = Color(0xFF998875);
const _accent = Color(0xFFE23725);

/// Formulário de produto. Devolve o produto montado, ou `null` se cancelado.
///
/// Em criação o `id` volta vazio — quem chama decide entre POST e PUT, e o
/// `ProdutoRequest` não carrega id de qualquer forma.
Future<Product?> showProductFormDialog(
  BuildContext context, {
  required String categoryId,
  Product? product,
}) {
  return showDialog<Product>(
    context: context,
    builder: (_) =>
        _ProductFormDialog(categoryId: categoryId, product: product),
  );
}

/// Formulário de adicional. Devolve `(name, price)`, ou `null` se cancelado.
Future<({String name, double price})?> showAdditionFormDialog(
  BuildContext context, {
  Addition? addition,
}) {
  return showDialog<({String name, double price})>(
    context: context,
    builder: (_) => _AdditionFormDialog(addition: addition),
  );
}

/// Formulário de categoria. Devolve `(name, imageUrl)` — `imageUrl` `null`
/// quando a categoria fica sem imagem —, ou `null` se cancelado. A foto é
/// enviada assim que escolhida; o formulário devolve só a URL.
Future<({String name, String? imageUrl})?> showCategoryFormDialog(
  BuildContext context, {
  Category? category,
}) {
  return showDialog<({String name, String? imageUrl})>(
    context: context,
    builder: (_) => _CategoryFormDialog(category: category),
  );
}

// ─── Produto ──────────────────────────────────────────────────────────────────

class _ProductFormDialog extends StatefulWidget {
  final String categoryId;
  final Product? product;

  const _ProductFormDialog({required this.categoryId, this.product});

  @override
  State<_ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<_ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _order;

  Product? get _product => widget.product;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: _product?.name ?? '');
    _description = TextEditingController(text: _product?.description ?? '');
    _price = TextEditingController(
      text: _product == null ? '' : brlAmount(_product!.price),
    );
    _order = TextEditingController(text: (_product?.order ?? 0).toString());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _order.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    String text(TextEditingController c) => c.text.trim();

    Navigator.of(context).pop(
      Product(
        id: _product?.id ?? '',
        categoryId: widget.categoryId,
        categoryName: _product?.categoryName ?? '',
        name: text(_name),
        description: text(_description).isEmpty ? null : text(_description),
        price: parseBrl(_price.text)!,
        available: _product?.available ?? true,
        // A imagem agora é por categoria; o formulário não edita mais a do
        // item, só repassa a que já existe para o PUT não apagá-la.
        imageUrl: _product?.imageUrl,
        order: int.tryParse(text(_order)) ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      title: _product == null ? 'Novo item' : 'Editar item',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'Nome',
              controller: _name,
              autofocus: true,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Informe o nome.' : null,
            ),
            _Field(
              label: 'Descrição',
              controller: _description,
              maxLines: 2,
              hint: 'Aparece embaixo do nome no app do cliente',
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Field(
                    label: 'Preço (R\$)',
                    controller: _price,
                    hint: '24,90',
                    validator: (v) =>
                        parseBrl(v ?? '') == null ? 'Preço inválido.' : null,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: _Field(label: 'Ordem', controller: _order, hint: '0'),
                ),
              ],
            ),
            if (_product != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'A disponibilidade é alterada pelo botão da lista — este '
                  'formulário não mexe nela.',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    color: _mutedText,
                    height: 1.35,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Adicional ────────────────────────────────────────────────────────────────

class _AdditionFormDialog extends StatefulWidget {
  final Addition? addition;

  const _AdditionFormDialog({this.addition});

  @override
  State<_AdditionFormDialog> createState() => _AdditionFormDialogState();
}

class _AdditionFormDialogState extends State<_AdditionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.addition?.name ?? '');
    _price = TextEditingController(
      text: widget.addition == null ? '' : brlAmount(widget.addition!.price),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(
      context,
    ).pop((name: _name.text.trim(), price: parseBrl(_price.text)!));
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      title: widget.addition == null ? 'Novo adicional' : 'Editar adicional',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'Nome',
              controller: _name,
              autofocus: true,
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Informe o nome.' : null,
            ),
            _Field(
              label: 'Preço (R\$)',
              controller: _price,
              hint: '4,00',
              validator: (v) =>
                  parseBrl(v ?? '') == null ? 'Preço inválido.' : null,
            ),
            Text(
              'O adicional só aparece para o cliente nas categorias em que '
              'estiver marcado.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: _mutedText,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Categoria ────────────────────────────────────────────────────────────────

class _CategoryFormDialog extends StatefulWidget {
  final Category? category;

  const _CategoryFormDialog({this.category});

  @override
  State<_CategoryFormDialog> createState() => _CategoryFormDialogState();
}

class _CategoryFormDialogState extends State<_CategoryFormDialog> {
  static const _maxBytes = 10 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;

  /// URL da imagem atual (a que já existia ou a que acabou de subir).
  String? _imageUrl;
  bool _uploading = false;
  String? _imageError;

  /// Fotos enviadas enquanto este formulário esteve aberto. As que não ficarem
  /// na categoria (formulário cancelado, ou trocada de novo antes de salvar)
  /// são apagadas do armazenamento ao fechar. A imagem que já existia antes
  /// quem apaga é o backend, depois que a troca é salva.
  final _uploadedHere = <String>[];
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.category?.name ?? '');
    _imageUrl = widget.category?.imageUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    _discardUnusedUploads();
    super.dispose();
  }

  void _discardUnusedUploads() {
    final keep = _saved ? _imageUrl : null;
    final service = deps.menuFullDependencies.menuService;
    for (final url in _uploadedHere) {
      if (url == keep) continue;
      // Melhor esforço: se falhar, sobra um arquivo órfão no storage, nada mais.
      unawaited(service.deleteImage(url).catchError((_) {}));
    }
  }

  /// Escolhe a foto no computador e já envia: o backend reduz e devolve a URL.
  Future<void> _pickImage() async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Imagens', extensions: ['jpg', 'jpeg', 'png']),
      ],
    );
    if (file == null || !mounted) return;

    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      setState(() => _imageError = 'Arquivo grande demais. O limite é 10 MB.');
      return;
    }

    setState(() {
      _uploading = true;
      _imageError = null;
    });
    try {
      final url = await deps.menuFullDependencies.menuService
          .uploadCategoryImage(bytes, file.name);
      _uploadedHere.add(url);
      if (mounted) setState(() => _imageUrl = url);
    } on ApiException catch (e) {
      if (mounted) setState(() => _imageError = e.message);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _submit() {
    // Salvar no meio do envio gravaria a categoria sem a foto nova.
    if (_uploading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _saved = true;
    Navigator.of(context).pop((name: _name.text.trim(), imageUrl: _imageUrl));
  }

  @override
  Widget build(BuildContext context) {
    return _FormShell(
      title: widget.category == null ? 'Nova categoria' : 'Editar categoria',
      onSubmit: _submit,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Field(
              label: 'Nome',
              controller: _name,
              autofocus: true,
              hint: 'Lanches, Bebidas…',
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Informe o nome.' : null,
            ),
            Text(
              'Imagem',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: _darkBrown,
              ),
            ),
            const SizedBox(height: 6),
            _ImagePicker(
              imageUrl: _imageUrl,
              uploading: _uploading,
              onPick: _pickImage,
              onRemove: () => setState(() {
                _imageUrl = null;
                _imageError = null;
              }),
            ),
            if (_imageError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _imageError!,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    color: _accent,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Opcional. JPEG ou PNG, até 10 MB — a foto é reduzida '
              'automaticamente. Vale para todos os itens da categoria.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: _mutedText,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prévia da imagem + botões de escolher e remover.
class _ImagePicker extends StatelessWidget {
  final String? imageUrl;
  final bool uploading;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  const _ImagePicker({
    required this.imageUrl,
    required this.uploading,
    required this.onPick,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;
    return Row(
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: const Color(0xFFF5F0EB),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFDDD5CB)),
          ),
          clipBehavior: Clip.antiAlias,
          child: uploading
              ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFEF7B00),
                    ),
                  ),
                )
              : hasImage
              ? Image.network(
                  imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.broken_image_outlined,
                    color: _mutedText,
                  ),
                )
              : const Icon(Icons.image_outlined, color: _mutedText, size: 28),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              OutlinedButton.icon(
                onPressed: uploading ? null : onPick,
                icon: const Icon(Icons.upload_rounded, size: 17),
                label: Text(
                  uploading
                      ? 'Enviando…'
                      : (hasImage ? 'Trocar imagem' : 'Escolher imagem'),
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _darkBrown,
                  side: const BorderSide(color: Color(0xFFDDD5CB)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
              ),
              if (hasImage && !uploading)
                TextButton(
                  onPressed: onRemove,
                  style: TextButton.styleFrom(foregroundColor: _accent),
                  child: Text(
                    'Remover imagem',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Peças compartilhadas ─────────────────────────────────────────────────────

class _FormShell extends StatelessWidget {
  final String title;
  final Widget child;
  final VoidCallback onSubmit;

  const _FormShell({
    required this.title,
    required this.child,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: GoogleFonts.bricolageGrotesque(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _darkBrown,
                ),
              ),
              const SizedBox(height: 18),
              child,
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(
                      'Cancelar',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w600,
                        color: _mutedText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: onSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    child: Text(
                      'Salvar',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint;
  final int maxLines;
  final bool autofocus;
  final String? Function(String?)? validator;

  const _Field({
    required this.label,
    required this.controller,
    this.hint,
    this.maxLines = 1,
    this.autofocus = false,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: BorderSide(color: color, width: width),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _darkBrown,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            autofocus: autofocus,
            maxLines: maxLines,
            validator: validator,
            style: GoogleFonts.plusJakartaSans(fontSize: 13.5),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                color: _mutedText.withValues(alpha: 0.7),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: border(const Color(0xFFDDD5CB)),
              enabledBorder: border(const Color(0xFFDDD5CB)),
              focusedBorder: border(const Color(0xFFEF7B00), 1.5),
              errorBorder: border(_accent),
              focusedErrorBorder: border(_accent, 1.5),
              errorStyle: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                color: _accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
