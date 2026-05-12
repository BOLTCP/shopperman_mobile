import 'package:flutter/material.dart';
import 'package:shopperman_mobile/services/brand_service.dart';

class BrandsToProduct extends StatefulWidget {
  const BrandsToProduct({super.key});

  @override
  State<BrandsToProduct> createState() => _BrandsToProductState();
}

class _BrandsToProductState extends State<BrandsToProduct> {
  List<Map<String, dynamic>> _brands = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBrands();
  }

  Future<void> _loadBrands() async {
    setState(() => _isLoading = true);
    try {
      final brands = await BrandService.getBrands();
      if (mounted) {
        setState(() {
          _brands = brands;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 100,
      child: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _brands.length,
              itemBuilder: (context, index) {
                final brand = _brands[index];
                return _buildBrandCard(brand);
              },
            ),
    );
  }

  Widget _buildBrandCard(Map<String, dynamic> brand) {
    return Container(
      width: 120,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: () {
            // TODO: Handle brand tap - filter products by brand
          },
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (brand['logo_url'] != null && brand['logo_url'].toString().isNotEmpty)
                  ClipOval(
                    child: Image.network(
                      brand['logo_url'],
                      width: 50,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.business, size: 50);
                      },
                    ),
                  )
                else
                  const Icon(Icons.business, size: 50),
                const SizedBox(height: 8),
                Text(
                  brand['brand_name'] ?? 'Нэр байхгүй',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
