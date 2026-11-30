import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

import '../../models/purchase_request_model.dart';
import '../../services/stock_transaction_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_formatters.dart';
import '../../utils/stock_status.dart';
import '../../widgets/owner_widgets.dart';
import 'owner_data.dart';

class OwnerPurchaseRequestDetailPage extends StatefulWidget {
  const OwnerPurchaseRequestDetailPage({
    super.key,
    required this.store,
    required this.requestId,
    required this.onSelectTab,
  });

  final OwnerDataStore store;
  final String requestId;
  final ValueChanged<int> onSelectTab;

  @override
  State<OwnerPurchaseRequestDetailPage> createState() =>
      _OwnerPurchaseRequestDetailPageState();
}

class _OwnerPurchaseRequestDetailPageState
    extends State<OwnerPurchaseRequestDetailPage> {
  final StockTransactionService _transactions = StockTransactionService();

  bool _isSubmitting = false;

  PurchaseRequestModel? _findRequest() {
    for (final request in widget.store.requests) {
      if (request.id == widget.requestId) return request;
    }
    return null;
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isError ? AppColors.ownerDanger : AppColors.ownerPrimary,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _errorText(Object error) {
    if (error is FirebaseFunctionsException) {
      final message = error.message ?? '';

      // Function belum di-deploy atau backend tidak terjangkau.
      if (error.code == 'unavailable' || message.toUpperCase() == 'NOT_FOUND') {
        return 'Cloud Functions belum tersedia. '
            'Pastikan fungsi sudah di-deploy.';
      }

      if (message.isNotEmpty) return message;

      return 'Terjadi kesalahan (${error.code}).';
    }

    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  Future<void> _approve() async {
    setState(() => _isSubmitting = true);

    try {
      await _transactions.approvePurchaseRequest(
        requestId: widget.requestId,
      );

      if (!mounted) return;
      _showMessage('Pengajuan pembelian disetujui.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorText(error), isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _reject() async {
    final notes = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );

    if (notes == null || !mounted) return;

    setState(() => _isSubmitting = true);

    try {
      await _transactions.rejectPurchaseRequest(
        requestId: widget.requestId,
        approvalNotes: notes,
      );

      if (!mounted) return;
      _showMessage('Pengajuan pembelian ditolak.');
    } catch (error) {
      if (!mounted) return;
      _showMessage(_errorText(error), isError: true);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OwnerTheme(
      child: ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final pendingCount = widget.store.pendingRequests.length;

          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  OwnerSubHeader(
                    title: 'Pengajuan Pembelian',
                    centerTitle: false,
                    trailing: pendingCount > 0
                        ? Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$pendingCount menunggu',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppColors.ownerMuted,
                              ),
                            ),
                          )
                        : null,
                  ),
                  Expanded(child: _buildBody()),
                ],
              ),
            ),
            bottomNavigationBar: OwnerBottomNav(
              currentIndex: 1,
              onTap: widget.onSelectTab,
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    final request = _findRequest();

    if (request == null) {
      return const OwnerStateMessage(
        icon: Icons.receipt_long_outlined,
        message: 'Pengajuan tidak ditemukan.',
      );
    }

    final stock = widget.store.warehouseStockOf(request.itemId);

    String stockText = 'Tidak tersedia';
    Color stockColor = AppColors.ownerMuted;

    if (stock != null) {
      final status = stockStatusOf(
        quantity: stock.quantity,
        minimumStock: stock.minimumStock,
      );

      stockText =
          '${AppFormatters.quantity(stock.quantity, stock.unit)} (${status.label})';
      stockColor = stockStatusColor(status);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        OwnerCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const OwnerItemIcon(
                icon: Icons.inventory_2_outlined,
                size: 40,
                foreground: AppColors.ownerWarning,
                background: AppColors.ownerWarningBg,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  request.itemName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ownerText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    AppFormatters.quantity(request.quantity, request.unit),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ownerText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  OwnerRequestStatusBadge(request: request),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OwnerCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  const Text(
                    'DETAIL PENGAJUAN',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.ownerMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ID: #${request.requestNumber}',
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.ownerMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.ownerBorder),
              _DetailRow(label: 'Nama Bahan', value: request.itemName),
              _DetailRow(
                label: 'Jumlah Diajukan',
                value: AppFormatters.quantity(request.quantity, request.unit),
              ),
              _DetailRow(
                label: 'Tanggal Pengajuan',
                value: AppFormatters.requestDate(request.createdAt),
              ),
              if (request.reason.trim().isNotEmpty)
                _DetailRow(label: 'Alasan', value: request.reason),
              const SizedBox(height: 4),
              const Divider(height: 1, color: AppColors.ownerBorder),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Stok Saat Ini:',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.ownerMuted,
                      ),
                    ),
                  ),
                  Flexible(
                    child: Text(
                      stockText,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: stockColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (request.isPending) ...[
          OwnerPrimaryButton(
            label: 'Setujui Pengajuan',
            isLoading: _isSubmitting,
            onPressed: _approve,
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _isSubmitting ? null : _reject,
              child: const Text(
                'Tolak Pengajuan',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ownerDanger,
                ),
              ),
            ),
          ),
        ] else
          _ProcessedInfo(request: request),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.ownerMuted,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.ownerText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Informasi hasil proses untuk pengajuan yang sudah tidak pending.
class _ProcessedInfo extends StatelessWidget {
  const _ProcessedInfo({required this.request});

  final PurchaseRequestModel request;

  @override
  Widget build(BuildContext context) {
    final byName = (request.approvedByName ?? '').trim();
    final notes = (request.approvalNotes ?? '').trim();
    final processedAt = request.approvedAt ?? request.updatedAt;

    return OwnerCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _DetailRow(
            label: request.isRejected ? 'Ditolak oleh' : 'Disetujui oleh',
            value: byName.isEmpty ? '-' : byName,
          ),
          _DetailRow(
            label: 'Waktu',
            value: AppFormatters.dateTime(processedAt),
          ),
          if (notes.isNotEmpty) _DetailRow(label: 'Catatan', value: notes),
        ],
      ),
    );
  }
}

// Dialog penolakan sesuai desain, ditambah kolom alasan wajib
// karena rejectPurchaseRequest mewajibkan approvalNotes.
class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();

    if (text.isEmpty) {
      setState(() => _errorText = 'Alasan penolakan wajib diisi.');
      return;
    }

    Navigator.pop(context, text);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Tolak Pengajuan?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.ownerText,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 2,
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              style: const TextStyle(fontSize: 14, color: AppColors.ownerText),
              decoration: InputDecoration(
                hintText: 'Tulis alasan penolakan',
                hintStyle: const TextStyle(
                  fontSize: 14,
                  color: AppColors.ownerMuted,
                ),
                errorText: _errorText,
                filled: true,
                fillColor: AppColors.ownerSurface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: AppColors.ownerPrimary,
                    width: 1.2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(
                        backgroundColor: AppColors.ownerDangerSoft,
                        foregroundColor: AppColors.ownerDanger,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.ownerPrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Ya',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}