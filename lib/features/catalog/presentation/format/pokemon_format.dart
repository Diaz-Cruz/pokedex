String formatDexNumber(int id) => '#${id.toString().padLeft(3, '0')}';

String formatApiName(String apiName) => apiName
    .split('-')
    .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
