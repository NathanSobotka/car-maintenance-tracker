/// Where to find a car's owner's manual (DESIGN.md, Owner's manual link).
///
/// Each address is the maker's own US owner page, checked to load on
/// 2026-12-09. Makers whose page refused the check or moved get a web search
/// for the exact car instead, so the link is never a guess.
library;

const Map<String, String> _ownerSites = {
  'acura': 'https://owners.acura.com/manuals',
  'chevrolet': 'https://www.chevrolet.com/support/vehicle/manuals-guides',
  'genesis': 'https://www.genesis.com/us/en/owners/manuals',
  'honda': 'https://owners.honda.com/vehicle-information/manuals',
  'hyundai': 'https://owners.hyundaiusa.com/us/en/resources/manuals-warranties.html',
  'infiniti': 'https://www.infinitiusa.com/owners/ownership/manuals-guides.html',
  'kia': 'https://owners.kia.com/content/owners/en/manuals.html',
  'mazda': 'https://www.mazdausa.com/owners',
  'mercedes-benz': 'https://www.mbusa.com/en/owners/manuals',
  'nissan': 'https://www.nissanusa.com/owners/ownership/manuals-guides.html',
  'subaru': 'https://www.subaru.com/owners/vehicle-resources.html',
  'toyota': 'https://www.toyota.com/owners/warranty-owners-manuals/',
  'volkswagen': 'https://www.vw.com/en/owners-and-services.html',
};

class ManualLink {
  const ManualLink(this.url, this.label);

  final Uri url;

  /// Says where the link goes: "Nissan's owner site" or "A web search".
  final String label;
}

/// The maker's owner page when known, otherwise a web search for
/// "year make model owner's manual".
ManualLink manualLinkFor({required int year, String? make, String? model}) {
  final m = make?.trim() ?? '';
  final site = _ownerSites[m.toLowerCase()];
  if (site != null) return ManualLink(Uri.parse(site), "$m's owner site");
  final query = [
    '$year',
    if (m.isNotEmpty) m,
    if (model != null && model.trim().isNotEmpty) model.trim(),
    "owner's manual",
  ].join(' ');
  return ManualLink(
    Uri.https('www.google.com', '/search', {'q': query}),
    'A web search',
  );
}
