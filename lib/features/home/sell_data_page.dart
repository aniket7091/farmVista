import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:gap/gap.dart';
import '../../widgets/translated_text.dart';
import 'model/sell_data.dart';
import 'services/sell_api_service.dart';

class SellDataPage extends StatefulWidget {
  final String? state;
  final String? pincode;
  final String? cropName;
  final List<SellData>? sellDataList;

  const SellDataPage({
    super.key,
    this.state,
    this.pincode,
    this.cropName,
    this.sellDataList,
  });

  @override
  State<SellDataPage> createState() => _SellDataPageState();
}

class _SellDataPageState extends State<SellDataPage> {
  List<SellData> sellDataList = [];
  bool isLoading = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.sellDataList != null) {
      sellDataList = widget.sellDataList!;
    } else {
      _loadSellData();
    }
  }

  Future<void> _loadSellData() async {
    try {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });

      final data = await SellApiService.searchMarkets(
        state: widget.state,
        cropName: widget.cropName,
      );

      setState(() {
        sellDataList = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        title: TranslatedText(
          'Market Prices',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 0,
        actions: [
          if (!isLoading)
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _loadSellData,
            ),
        ],
      ),
      body: Column(
        children: [
          // Search summary card
          if (widget.state != null || widget.cropName != null)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withValues(alpha: 0.1),
                    spreadRadius: 1,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),

          // Results
          Expanded(
            child: isLoading
                ? const Center(
              child: SizedBox(
                height: 100,
                width: 100,
                child: CircularProgressIndicator.adaptive(
                  backgroundColor: Colors.green,
                  strokeWidth: 8,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                ),
              ),
            )
                : errorMessage != null
                ? _buildErrorState()
                : sellDataList.isEmpty
                ? _buildEmptyState()
                : RefreshIndicator(
              onRefresh: _loadSellData,
              color: Colors.green.shade700,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: sellDataList.length,
                itemBuilder: (context, index) {
                  final sellData = sellDataList[index];
                  return _buildMarketCard(sellData, index + 1);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildMarketCard(SellData data, int rank) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.green.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TranslatedText(
                    '#$rank',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                ),
                const Gap(12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TranslatedText(
                        data.commodity,
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade900,
                        ),
                      ),
                      TranslatedText(
                        data.variety,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Gap(12),
            _buildDetailRow(Icons.store, 'Market', data.market),
            const Gap(8),
            _buildDetailRow(Icons.location_on, 'Location', '${data.district}, ${data.state}'),
            const Gap(12),
            const Divider(),
            const Gap(8),
            Row(
              children: [
                Expanded(
                  child: _buildPriceBox('Min Price', data.minPrice, Colors.blue),
                ),
                const Gap(8),
                Expanded(
                  child: _buildPriceBox('Max Price', data.maxPrice, Colors.red),
                ),
                const Gap(8),
                Expanded(
                  child: _buildPriceBox('Modal Price', data.modalPrice, Colors.green),
                ),
              ],
            ),
            const Gap(12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 14, color: Colors.grey.shade600),
                    const Gap(4),
                    TranslatedText(
                      data.arrivalDate,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: TranslatedText(
                    data.grade,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.orange.shade800,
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

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade600),
        const Gap(8),
        TranslatedText(
          '$label: ',
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: Colors.grey.shade600,
          ),
        ),
        Expanded(
          child: TranslatedText(
            value,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPriceBox(String label, String price, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          TranslatedText(
            label,
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: Colors.grey.shade700,
            ),
          ),
          const Gap(4),
          Text(
            '₹$price',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.green.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const Gap(16),
          TranslatedText(
            'Error loading data',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Gap(8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              errorMessage!,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          const Gap(16),
          ElevatedButton(
            onPressed: _loadSellData,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey.shade400),
          const Gap(16),
          TranslatedText(
            'No markets found',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const Gap(8),
          TranslatedText(
            'Try adjusting your search criteria',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
          const Gap(16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
            ),
            child: const TranslatedText('Back to Search'),
          ),
        ],
      ),
    );
  }
}
